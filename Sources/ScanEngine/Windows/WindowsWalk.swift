import Foundation
import MacontrolCore
import WinSDK

/// One entry of a folder, as Windows lists it.
struct WindowsEntry {
    var name: String
    var attributes: UInt32
    /// What kind of link or placeholder it is, 0 for everything else.
    var tag: UInt32
    var index: UInt64
    var allocated: UInt64
    var logical: UInt64
    var newest: Int64
    /// Filled in only when the walk is asked to: it takes opening the file.
    var linkCount = 1

    var isFolder: Bool { attributes & 0x10 != 0 }
    /// A symbolic link or a junction. Its target is counted where it really is.
    var isLink: Bool { attributes & 0x400 != 0 && tag & 0x2000_0000 != 0 }
    /// Kept online only (OneDrive and the like): reading it, or listing it, would download it.
    var isOnlineOnly: Bool { attributes & (isFolder ? 0x4_0000 : 0x40_1000) != 0 }
    var isWalkable: Bool { isFolder && !isLink && !isOnlineOnly }
}

/// The parallel folder walk on Windows, the counterpart of `FolderWalk`: a fixed pool of blocking threads takes folders
/// from one stack and lists each with `FileIdBothDirectoryInfo`, which hands out ids, on-disk sizes and times in bulk.
/// `add` and `flag` are only ever called under the walk's lock.
final class WindowsWalk: @unchecked Sendable {
    // @unchecked: everything below is guarded by `condition`.
    private let condition = NSCondition()
    private var waiting: [(path: String, node: Int)]
    private var listing = 0
    private var isCancelled = false
    private let readsLinkCounts: Bool
    /// Returns a node for each walkable entry, in order. The walk lists those folders next.
    private let add: ([WindowsEntry], Int) -> [Int]
    private let flag: (Int, NodeFlags) -> Void

    init(_ roots: [(path: String, node: Int)], readsLinkCounts: Bool = false, add: @escaping ([WindowsEntry], Int) -> [Int], flag: @escaping (Int, NodeFlags) -> Void) {
        waiting = roots
        self.readsLinkCounts = readsLinkCounts
        self.add = add
        self.flag = flag
    }

    /// Blocks until every folder is listed. `progress` is called about ten times a second.
    func run(options: ScanOptions, cancellation: Cancellation, progress: (() -> Void)? = nil) throws {
        cancellation.onCancel { [self] in
            condition.lock()
            isCancelled = true
            condition.broadcast()
            condition.unlock()
        }
        let group = DispatchGroup()
        for _ in 0..<options.resolvedWorkerCount {
            group.enter()
            Thread { [self] in
                work()
                group.leave()
            }.start()
        }
        while group.wait(timeout: .now() + 0.1) == .timedOut {
            condition.lock()
            progress?()
            condition.unlock()
        }
        if cancellation.isCancelled { throw CancellationError() }
    }

    private func work() {
        let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: 1 << 16, alignment: 8)
        defer { buffer.deallocate() }
        condition.lock()
        defer { condition.unlock() }
        while true {
            while waiting.isEmpty, listing > 0, !isCancelled { condition.wait() }
            guard !isCancelled, let folder = waiting.popLast() else { return }
            listing += 1
            condition.unlock()
            var (entries, problem) = Self.list(folder.path, into: buffer)
            if readsLinkCounts {
                for index in entries.indices where !entries[index].isFolder && !entries[index].isLink && entries[index].allocated > 0 {
                    entries[index].linkCount = (try? WindowsFile(Self.join(folder.path, entries[index].name)))?.linkCount ?? 1
                }
            }
            condition.lock()
            listing -= 1
            if let problem { flag(folder.node, problem) }
            let nodes = add(entries, folder.node)
            for (entry, node) in zip(entries.lazy.filter(\.isWalkable), nodes) { waiting.append((Self.join(folder.path, entry.name), node)) }
            condition.broadcast()
        }
    }

    static func join(_ folder: String, _ name: String) -> String { folder.hasSuffix("/") ? folder + name : folder + "/" + name }

    /// The folder's entries, and what went wrong if the list is not complete.
    static func list(_ path: String, into buffer: UnsafeMutableRawBufferPointer) -> ([WindowsEntry], NodeFlags?) {
        let folder: WindowsFile
        do {
            folder = try WindowsFile(path, access: WindowsFile.list)
        } catch {
            return ([], (error as? WindowsError)?.isDenied == true ? .unreadable : .incomplete)
        }
        var entries: [WindowsEntry] = []
        while GetFileInformationByHandleEx(folder.handle, FileIdBothDirectoryInfo, buffer.baseAddress, UInt32(buffer.count)) {
            var start = 0
            while true {
                // FILE_ID_BOTH_DIR_INFO, field by field.
                func field<T>(_ offset: Int, _ type: T.Type) -> T { buffer.loadUnaligned(fromByteOffset: start + offset, as: type) }
                let attributes = field(56, UInt32.self), length = Int(field(60, UInt32.self)) / 2
                let name = UnsafeRawBufferPointer(rebasing: buffer[(start + 104)..<(start + 104 + length * 2)]).withMemoryRebound(to: UInt16.self) {
                    String(decoding: $0, as: UTF16.self)
                }
                if name != ".", name != ".." {
                    var entry = WindowsEntry(
                        name: name, attributes: attributes, tag: attributes & 0x400 != 0 ? field(64, UInt32.self) : 0,
                        index: UInt64(bitPattern: field(96, Int64.self)), allocated: UInt64(max(0, field(48, Int64.self))),
                        logical: UInt64(max(0, field(40, Int64.self))), newest: max(field(8, Int64.self), field(24, Int64.self), field(32, Int64.self))
                    )
                    // The folder's own list keeps the full size of a compressed or sparse file.
                    if attributes & 0xA00 != 0, !entry.isFolder { entry.allocated = compressedSize(join(path, name)) ?? entry.allocated }
                    entries.append(entry)
                }
                let next = Int(field(0, UInt32.self))
                if next == 0 { break }
                start += next
            }
        }
        // 18: no more files.
        return (entries, GetLastError() == 18 ? nil : .incomplete)
    }

    private static func compressedSize(_ path: String) -> UInt64? {
        var high: DWORD = 0
        let low = path.windowsPath.withCString(encodedAs: UTF16.self) { GetCompressedFileSizeW($0, &high) }
        return low == UInt32.max && GetLastError() != 0 ? nil : UInt64(high) << 32 | UInt64(low)
    }
}

import Foundation
import MacontrolCore

public struct DuplicateFile: Sendable, Hashable, Identifiable {
    public var url: URL
    public var identity: FileIdentity
    public var allocated: UInt64
    public var created: Date?
    public var id: URL { url }

    public init(url: URL, identity: FileIdentity, allocated: UInt64, created: Date?) {
        self.url = url
        self.identity = identity
        self.allocated = allocated
        self.created = created
    }
}

/// Files that hold the same bytes. The first is the one macontrol suggests keeping.
public struct DuplicateGroup: Sendable, Hashable, Identifiable {
    public var files: [DuplicateFile]
    /// The length of each file.
    public let size: UInt64
    public let id: FileIdentity

    public init(files: [DuplicateFile], size: UInt64) {
        self.files = files
        self.size = size
        id = files[0].identity
    }

    /// What goes when only the first one stays, at most: clones share their bytes, so removing one frees less.
    public var extra: UInt64 { files.dropFirst().reduce(0) { $0 + $1.allocated } }
}

public struct DuplicateScan: Sendable, Equatable {
    /// The group with the most to gain first.
    public var groups: [DuplicateGroup]
    /// Files of a size that others have too, which could not be read and so are in no group.
    public var unread: Int
    /// Folders that could not be looked into, or only in part. Nobody knows what lies in them.
    public var unreadFolders: Int

    public init(groups: [DuplicateGroup], unread: Int, unreadFolders: Int) {
        self.groups = groups
        self.unread = unread
        self.unreadFolders = unreadFolders
    }

    /// Nil when everything was read.
    public var unreadNote: String? {
        let parts = [(unread, "file"), (unreadFolders, "folder")].filter { $0.0 > 0 }.map { "\($0.0.formatted()) \($0.1)\($0.0 == 1 ? "" : "s")" }
        return parts.isEmpty ? nil : parts.joined(separator: " and ") + " could not be read."
    }
}

public enum DuplicateProgress: Sendable, Equatable {
    case listing(files: Int)
    case comparing(done: UInt64, of: UInt64)
}

/// Finding files that hold the same bytes: same length, then the same first and last 64 KB, then a hash of everything.
/// The hash only sorts files into groups. What proves a copy is `FileBytes.areCopies`, right before one is moved
/// (Safety, `TrashItem.requiresCopy`).
extension ScanEngine {
    /// Small files are many and free little.
    public static let smallestDuplicate: UInt64 = 1_000_000

    /// Leaves out what belongs together, where a file missing next to its twin breaks something: apps and other packages,
    /// libraries that programs load, caches, hidden folders, code projects, the home folder's Library and the places where
    /// software for everyone goes. Also files with several names, because taking one name away frees nothing, and files
    /// that are only in the cloud.
    public func duplicates(
        in folder: URL, minimumSize: UInt64 = ScanEngine.smallestDuplicate,
        progress: @escaping @Sendable (DuplicateProgress) -> Void = { _ in }
    ) async throws -> DuplicateScan {
        var folder = folder, tree: ScanTree?
        #if os(macOS)
        // `~/Dropbox` is a link. Safety takes nothing that is named through one.
        if let real = realpath(folder.path, nil) {
            folder = URL(fileURLWithPath: String(cString: real))
            free(real)
        }
        #endif
        for try await event in scan(folder) {
            switch event {
            case .progress(let state): progress(.listing(files: state.filesVisited))
            case .completed(let completed): tree = completed
            }
        }
        guard let tree else { throw CancellationError() }
        return try await Self.onOwnThread { try Self.group(tree, minimumSize: max(minimumSize, 1), cancellation: $0, progress: progress) }
    }

    private static func group(
        _ tree: ScanTree, minimumSize: UInt64, cancellation: Cancellation, progress: @escaping @Sendable (DuplicateProgress) -> Void
    ) throws -> DuplicateScan {
        let found = candidates(in: tree, minimumSize: minimumSize)
        let sizes = Dictionary(grouping: found.files, by: tree.logicalSize)
            .filter { $1.count > 1 }.sorted { $0.key * UInt64($0.value.count) > $1.key * UInt64($1.value.count) }
        let work = DuplicateWork(total: sizes.reduce(0) { $0 + $1.key * UInt64($1.value.count) }, unreadFolders: found.unreadFolders, progress: progress)
        DispatchQueue.concurrentPerform(iterations: sizes.count) { index in
            let (size, nodes) = sizes[index]
            guard !cancellation.isCancelled else { return }
            // This thread is not the one that `onOwnThread` prepared, and others use it after this.
            let restore = prepareSharedThread()
            defer { restore() }
            let files = nodes.map { (url: tree.url(of: $0), node: $0) }
            var unread = 0
            func sorted(_ files: [(url: URL, node: Int)], by hash: (URL) -> Int?) -> [[(url: URL, node: Int)]] {
                var groups: [Int: [(url: URL, node: Int)]] = [:]
                for file in files where !cancellation.isCancelled {
                    if let hash = hash(file.url) { groups[hash, default: []].append(file) } else { unread += 1 }
                }
                return groups.values.filter { $0.count > 1 }
            }
            let alike = sorted(files) { endsHash(of: $0, size: size) }
            work.add(done: size * UInt64(files.count - alike.reduce(0) { $0 + $1.count }))
            let groups = alike.flatMap { sorted($0) { hash(of: $0, size: size, cancellation: cancellation) { work.add(done: $0) } } }
            work.add(groups.map { files in
                DuplicateGroup(files: files.map { file in
                    DuplicateFile(
                        url: file.url, identity: tree.identity(of: file.node), allocated: tree.allocatedSize(of: file.node),
                        created: (try? FileManager.default.attributesOfItem(atPath: file.url.path))?[.creationDate] as? Date
                    )
                }.sorted(by: isBetterToKeep), size: size)
            }, unread: unread)
        }
        if cancellation.isCancelled { throw CancellationError() }
        return work.result
    }

    /// Nodes of the files worth comparing, and how many of the folders on the way could not be read.
    static func candidates(in tree: ScanTree, minimumSize: UInt64, programs: [URL] = [FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(systemFolder)] + sharedFolders) -> (files: [Int], unreadFolders: Int) {
        // By identity: a path has many spellings.
        let programs = Set(programs.compactMap(FileIdentity.init(url:)))
        var found: [Int] = [], unread = 0, folders = [ScanTree.root]
        while let folder = folders.popLast() {
            let children = tree.children(of: folder)
            // The root was the user's choice.
            guard folder == ScanTree.root || !isOneThing(tree.name(of: folder), Set(children.map { tree.name(of: $0).lowercased() })) else { continue }
            if !tree.flags(of: folder).isDisjoint(with: [.unreadable, .incomplete]) { unread += 1 }
            for child in children {
                let flags = tree.flags(of: child)
                if flags.contains(.directory) {
                    let name = tree.name(of: child)
                    guard flags.isDisjoint(with: [.package, .mountPoint, .systemProtected]), !name.hasPrefix("."), !Here.isTrash(folder: name), !programFolders.contains(name.lowercased()),
                          !packages.contains(name.nameExtension),
                          !programs.contains(tree.identity(of: child)) else { continue }
                    folders.append(child)
                } else if flags.isDisjoint(with: [.symlink, .dataless, .hardLinked, .systemProtected]), tree.logicalSize(of: child) >= minimumSize,
                          !tree.name(of: child).hasPrefix("."), !isProgramPart(tree.name(of: child)) {
                    found.append(child)
                }
            }
        }
        return (found, unread)
    }

    private static let programFolders: Set = ["node_modules", "site-packages", "cache", "caches"]
    private static let programParts: Set = ["a", "aar", "dll", "dylib", "jar", "lib", "node", "o", "pyd", "so"]
    /// Folders that are one document or one program. macOS knows most of them only while the app they belong to is
    /// installed, and Windows knows none.
    private static let packages: Set = [
        "app", "aplibrary", "band", "bundle", "fcpbundle", "framework", "imovielibrary", "logicx", "lrdata", "lrlibrary", "musiclibrary", "photoslibrary",
        "pvm", "sparsebundle", "tvlibrary", "utm", "vmwarevm", "xcframework",
    ]

    /// `libz.so` and `libz.so.1.2`.
    private static func isProgramPart(_ name: String) -> Bool {
        let name = name.lowercased()
        return programParts.contains(name.nameExtension) || name.contains(".so.")
    }

    /// A folder whose files belong together, by what lies in it: a code project, the Library of another Mac or a backup, or a
    /// program with its libraries beside it. Downloads often hold an installer and a loose library, and are no program.
    private static func isOneThing(_ name: String, _ children: Set<String>) -> Bool {
        if children.contains(".git") || (name == "Library" && children.contains("application support")) { return true }
        return !["downloads", "desktop"].contains(name.lowercased()) && children.contains { $0.hasSuffix(".dll") } && children.contains { $0.hasSuffix(".exe") }
    }

    #if os(Windows)
    private static let systemFolder = "AppData"
    private static let sharedFolders = ["ProgramFiles", "ProgramFiles(x86)", "ProgramData", "SystemRoot"].compactMap { Here.environment($0) }.map(URL.init(fileURLWithPath:))
    #else
    private static let systemFolder = "Library"
    private static let sharedFolders = ["/Applications", "/Library", "/System", "/opt", "/private", "/usr"].map(URL.init(fileURLWithPath:))
    #endif

    /// A file someone filed beats one that still lies in Downloads, a plain name beats "report copy", then the older one.
    static func isBetterToKeep(_ a: DuplicateFile, _ b: DuplicateFile) -> Bool {
        func rank(_ file: DuplicateFile) -> (Int, Int, Date, String) {
            let name = file.url.deletingPathExtension().lastPathComponent.lowercased()
            let isNamedAsCopy = name.contains(/[ _-](copy|kopya)( ?\d+)?$|\(\d+\)$| \d$/)
            return (file.url.pathComponents.contains("Downloads") ? 1 : 0, isNamedAsCopy ? 1 : 0, file.created ?? .distantFuture, file.url.path)
        }
        return rank(a) < rank(b)
    }

    private static let end = 1 << 16

    /// What sets a file apart when it is not as long as the scan said: it changed since, or it has a second part that the
    /// scan counted too (a resource fork); and when it has another name or other streams, which the scan can't tell on Windows. It has no
    /// copies then, but it is not unread either.
    private static func ofItsOwn(_ url: URL) -> Int { url.hashValue }

    private static func endsHash(of url: URL, size: UInt64) -> Int? {
        guard let file = FileBytes(url) else { return nil }
        guard file.size == size, !file.hasOtherNames else { return ofItsOwn(url) }
        return withUnsafeTemporaryAllocation(byteCount: end, alignment: 16) { buffer in
            var hasher = Hasher()
            for offset in [0, size > UInt64(end) ? size - UInt64(end) : 0] {
                guard let count = file.read(at: offset, into: buffer) else { return nil }
                hasher.combine(bytes: UnsafeRawBufferPointer(rebasing: buffer[..<count]))
            }
            return hasher.finalize()
        }
    }

    private static func hash(of url: URL, size: UInt64, cancellation: Cancellation, read: (UInt64) -> Void) -> Int? {
        guard let file = FileBytes(url) else { return nil }
        guard file.size == size, !file.hasSecondPart else { return ofItsOwn(url) }
        let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: 1 << 20, alignment: 16)
        defer { buffer.deallocate() }
        var hasher = Hasher(), offset: UInt64 = 0
        while offset < size {
            guard !cancellation.isCancelled, let count = file.read(at: offset, into: buffer), count > 0 else { return nil }
            hasher.combine(bytes: UnsafeRawBufferPointer(rebasing: buffer[..<count]))
            offset += UInt64(count)
            read(UInt64(count))
        }
        return hasher.finalize()
    }
}

/// What the threads that compare found so far.
private final class DuplicateWork: @unchecked Sendable {
    // @unchecked: everything that changes is guarded by `lock`.
    private let lock = NSLock()
    private let total: UInt64
    private let progress: @Sendable (DuplicateProgress) -> Void
    private var done: UInt64 = 0, told = Date.distantPast
    private var groups: [DuplicateGroup] = [], unread = 0
    private let unreadFolders: Int

    init(total: UInt64, unreadFolders: Int, progress: @escaping @Sendable (DuplicateProgress) -> Void) {
        (self.total, self.unreadFolders, self.progress) = (total, unreadFolders, progress)
    }

    /// Tells about ten times a second at most.
    func add(done bytes: UInt64) {
        let news: DuplicateProgress? = lock.withLock {
            done += bytes
            guard Date().timeIntervalSince(told) > 0.1 else { return nil }
            told = Date()
            return .comparing(done: min(done, total), of: total)
        }
        if let news { progress(news) }
    }

    func add(_ found: [DuplicateGroup], unread: Int) {
        lock.withLock {
            groups += found
            self.unread += unread
        }
    }

    var result: DuplicateScan {
        func gain(_ group: DuplicateGroup) -> UInt64 { group.size * UInt64(group.files.count - 1) }
        return lock.withLock {
            DuplicateScan(groups: groups.sorted { (gain($0), $1.files[0].url.path) > (gain($1), $0.files[0].url.path) }, unread: unread, unreadFolders: unreadFolders)
        }
    }
}

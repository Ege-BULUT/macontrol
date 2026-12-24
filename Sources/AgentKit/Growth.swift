#if canImport(CryptoKit)
import CryptoKit
#endif
import Foundation
import MacontrolCore

/// "What grew since last time": folder totals from earlier scans, kept privately (0700 folder, no file names below the
/// folders listed), compared with a new one.
public struct GrowthStore: Sendable {
    public struct Snapshot: Codable, Sendable, Hashable {
        public var date: Date
        public var total: UInt64
        /// Folders of at least `floor` bytes, to `maxDepth` levels, by path.
        public var folders: [String: UInt64]

        public init(date: Date, total: UInt64, folders: [String: UInt64]) {
            self.date = date
            self.total = total
            self.folders = folders
        }
    }

    public struct Change: Codable, Sendable, Hashable {
        public var path: String
        /// Zero when the folder is new, or was under the floor.
        public var before: UInt64
        public var after: UInt64
        public var delta: Int64 { Int64(clamping: after) - Int64(clamping: before) }
    }

    static let floor: UInt64 = 10_000_000
    static let maxDepth = 6
    static let kept = 12
    let folder: URL

    public init(folder: URL = Here.folder.appendingPathComponent("growth")) {
        self.folder = folder
    }

    public static func snapshot(of tree: ScanTree, date: Date = Date()) -> Snapshot {
        var folders: [String: UInt64] = [:]
        var level = [ScanTree.root]
        for _ in 0..<maxDepth {
            level = level.flatMap(tree.children(of:)).filter { tree.flags(of: $0).contains(.directory) && tree.allocatedSize(of: $0) >= floor }
            for node in level { folders[tree.url(of: node).path] = tree.allocatedSize(of: node) }
        }
        return Snapshot(date: date, total: tree.allocatedSize(of: ScanTree.root), folders: folders)
    }

    /// Oldest first.
    public func history(of root: URL) -> [Snapshot] {
        guard let data = try? retryingWhileInUse({ try Data(contentsOf: file(root)) }) else { return [] }
        return (try? SessionStore.decoder.decode([Snapshot].self, from: data)) ?? []
    }

    /// Adds a snapshot. Two within an hour count as one, and the earlier stays: asking twice must not lose the
    /// point to compare with.
    public func add(_ snapshot: Snapshot, of root: URL) throws {
        var all = history(of: root)
        if let last = all.last, snapshot.date.timeIntervalSince(last.date) < 3600 { return }
        all.append(snapshot)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let data = try SessionStore.encoder.encode(Array(all.suffix(Self.kept)))
        try retryingWhileInUse { try data.write(to: file(root), options: .atomic) }
    }

    /// Changes of at least `minimum` bytes, biggest first. A folder whose change is mostly one subfolder's is left out:
    /// the subfolder says more.
    public static func changes(from old: Snapshot, to new: Snapshot, minimum: Int64 = 50_000_000) -> [Change] {
        let all = Set(old.folders.keys).union(new.folders.keys).map {
            Change(path: $0, before: old.folders[$0] ?? 0, after: new.folders[$0] ?? 0)
        }.filter { abs($0.delta) >= minimum }
        var explained = Set<String>()
        for change in all {
            let parent = change.path.parentPath
            if let above = all.first(where: { $0.path == parent }), change.delta.signum() == above.delta.signum(),
               Double(abs(change.delta)) >= 0.8 * Double(abs(above.delta)) { explained.insert(parent) }
        }
        return all.filter { !explained.contains($0.path) }.sorted { ($1.delta.magnitude, $0.path) < ($0.delta.magnitude, $1.path) }
    }

    private func file(_ root: URL) -> URL {
        let path = Array(root.standardizedFileURL.path.utf8)
        #if canImport(CryptoKit)
        let name = SHA256.hash(data: path).prefix(8).map { String(format: "%02x", $0) }.joined()
        #else
        // FNV-1a. The name only has to tell the user's own folders apart.
        let name = String(path.reduce(UInt64(0xcbf2_9ce4_8422_2325)) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 }, radix: 16)
        #endif
        return folder.appendingPathComponent(name + ".json")
    }
}

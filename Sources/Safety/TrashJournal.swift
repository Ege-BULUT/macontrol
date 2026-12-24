#if os(macOS)
import Darwin
#endif
import Foundation
import MacontrolCore

/// One line of the undo journal (JSON Lines, mode 0600).
public struct JournalEntry: Codable, Sendable, Hashable {
    public var batch: UUID
    public var date: Date
    public var originalPath: String
    /// Where it went in the Trash; nil when it was deleted permanently.
    public var trashedPath: String?
    public var identity: FileIdentity
    public var allocated: UInt64
    public var restored: Bool
    /// The local snapshot made before this batch, if any.
    public var restorePoint: String?
    /// Moved by the administrator helper: no in-app Undo (DESIGN-debloat D12). Absent in older lines = false.
    public var asAdministrator: Bool
    /// A permanent delete that removed only part of it: where the rest waits in the Trash, so History can say
    /// "partly deleted" instead of "freed" (T-0073 review 1). Nil otherwise, and in older lines.
    public var leftInTrash: String?
    /// The agent that proposed the removal ("Claude Code"), and its reason for this item. Nil when a person started it
    /// in the app, and in older lines.
    public var agent: String?
    public var reason: String?

    public var isPermanent: Bool { trashedPath == nil }

    public init(
        batch: UUID, date: Date, originalPath: String, trashedPath: String?, identity: FileIdentity,
        allocated: UInt64, restored: Bool, restorePoint: String? = nil, asAdministrator: Bool = false, leftInTrash: String? = nil,
        agent: String? = nil, reason: String? = nil
    ) {
        self.batch = batch
        self.date = date
        self.originalPath = originalPath
        self.trashedPath = trashedPath
        self.identity = identity
        self.allocated = allocated
        self.restored = restored
        self.restorePoint = restorePoint
        self.asAdministrator = asAdministrator
        self.leftInTrash = leftInTrash
        self.agent = agent
        self.reason = reason
    }

    public init(from decoder: any Decoder) throws {
        let line = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            batch: try line.decode(UUID.self, forKey: .batch),
            date: try line.decode(Date.self, forKey: .date),
            originalPath: try line.decode(String.self, forKey: .originalPath),
            trashedPath: try line.decodeIfPresent(String.self, forKey: .trashedPath),
            identity: try line.decode(FileIdentity.self, forKey: .identity),
            allocated: try line.decode(UInt64.self, forKey: .allocated),
            restored: try line.decode(Bool.self, forKey: .restored),
            restorePoint: try line.decodeIfPresent(String.self, forKey: .restorePoint),
            asAdministrator: try line.decodeIfPresent(Bool.self, forKey: .asAdministrator) ?? false,
            leftInTrash: try line.decodeIfPresent(String.self, forKey: .leftInTrash),
            agent: try line.decodeIfPresent(String.self, forKey: .agent),
            reason: try line.decodeIfPresent(String.self, forKey: .reason)
        )
    }
}

/// The undo journal: one JSON line per trashed item and one per restore, in a 0700 folder, mode 0600.
/// Lines are only ever appended and synced one by one, so a crash mid-batch loses at most the line
/// being written, and the item it describes still sits in the Trash under its own name (F-0036).
struct TrashJournal {
    let url: URL

    func openForAppending() throws -> FileHandle {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]
        )
        #if os(Windows)
        // The folder is in the user's own AppData, which Windows keeps from other accounts.
        if !FileManager.default.fileExists(atPath: url.path) { try Data().write(to: url, options: .withoutOverwriting) }
        let handle = try retryingWhileInUse { try FileHandle(forUpdating: url) }
        let size = try handle.seekToEnd()
        if size > 0 {
            try handle.seek(toOffset: size - 1)
            let isTorn = try handle.read(upToCount: 1) != Data([0x0A])
            try handle.seekToEnd()
            if isTorn { try handle.write(contentsOf: Data([0x0A])) }
        }
        return handle
        #else
        let fd = open(url.path, O_RDWR | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        // Close a line torn by a crash, so the next entry starts on a line of its own.
        var last: UInt8 = 0x0A
        let size = lseek(fd, 0, SEEK_END)
        if size > 0 && pread(fd, &last, 1, size - 1) == 1 && last != 0x0A {
            try handle.write(contentsOf: Data([0x0A]))
        }
        return handle
        #endif
    }

    static func append(_ entry: JournalEntry, to handle: FileHandle) throws {
        var line = try encoder.encode(entry)
        line.append(0x0A)
        try handle.write(contentsOf: line)
        try handle.synchronize()
    }

    /// Trash entries newest first, each marked restored when a later restore line names it.
    /// A line that does not decode (the torn tail of a crash) is skipped.
    func entries() -> [JournalEntry] {
        guard let data = try? retryingWhileInUse({ try Data(contentsOf: url) }) else { return [] }
        var entries: [JournalEntry] = []
        var indexByMove: [String: Int] = [:]
        for line in data.split(separator: 0x0A) {
            guard let entry = try? Self.decoder.decode(JournalEntry.self, from: Data(line)) else { continue }
            // A permanent line has no Trash path, so no restore line can name it.
            let move = entry.trashedPath.map { "\(entry.batch.uuidString)\n\($0)" }
            if !entry.restored {
                if let move { indexByMove[move] = entries.count }
                entries.append(entry)
            } else if let move, let index = indexByMove[move] {
                entries[index].restored = true
            }
        }
        return entries.reversed()
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}

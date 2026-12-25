import Foundation
import MacontrolCore

/// The only code in macontrol that moves user files on Windows (enforced by SafetyTests/SinkAuditTests, on macOS).
/// Items go to the Recycle Bin, journaled for Undo; nothing is ever deleted for good, and never as administrator.
///
/// Each item is opened once. Its real path, its identity and the move all go through that handle, so nothing can be put
/// in its place between the check and the move.
public actor TrashService {
    public let journalURL: URL
    let home: URL

    public init(journalURL: URL = TrashService.defaultJournalURL, home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.journalURL = journalURL
        self.home = home
    }

    public static var defaultJournalURL: URL { Here.folder.appendingPathComponent("trash-journal.jsonl") }

    public func moveToTrash(_ items: [TrashItem], cloudConfirmed: Bool = false) -> TrashReport {
        remove(items, mode: .trash, cloudConfirmed: cloudConfirmed)
    }

    /// Checks and moves each item on its own, continuing past refusals and failures. Outcomes follow the order of `items`.
    /// `administrator` and `restorePoint` are always nil here: Windows has neither.
    public func remove(
        _ items: [TrashItem], mode: DeletionMode, cloudConfirmed: Bool = false, administrator: PrivilegedLauncher? = nil,
        restorePoint: String? = nil, origin: RemovalOrigin? = nil
    ) -> TrashReport {
        let batch = UUID()
        // Leaving parts of a folder behind and deleting for good are the window's, on macOS.
        guard mode == .trash, items.allSatisfy({ $0.keep.isEmpty && $0.requiresGone == nil }) else {
            return TrashReport(batch: batch, outcomes: items.map { .refused($0.url, .notImplemented) })
        }
        let journal: FileHandle
        do {
            journal = try TrashJournal(url: journalURL).openForAppending()
        } catch {
            let message = "The undo journal could not be opened: \(error.localizedDescription)"
            return TrashReport(batch: batch, outcomes: items.map { .failed($0.url, message: message) })
        }
        defer { try? journal.close() }
        let policy = ProtectionPolicy(home: home, journal: journalURL)
        var journalError: String?
        func move(_ item: TrashItem) -> TrashOutcome {
            // Nothing more moves without a record.
            if let journalError { return .failed(item.url, message: journalError) }
            let open: WindowsFile, path: String
            do {
                open = try WindowsFile(item.url.path, access: WindowsFile.readAttributes | WindowsFile.delete)
                path = try open.path()
            } catch {
                if (error as? WindowsError)?.isInUse == true { return .failed(item.url, message: Self.inUse) }
                return .refused(item.url, ProtectedPaths.refusal(for: error))
            }
            if let reason = policy.refusal(open, cloudConfirmed: cloudConfirmed) { return .refused(item.url, reason) }
            if let expected = item.expectedIdentity, expected != open.identity { return .refused(item.url, .identityChanged) }
            if let copy = item.requiresCopy {
                guard let stays = try? WindowsFile(copy.path).path(), !TrashItem.isInTrash(stays),
                      FileBytes.areCopies(URL(fileURLWithPath: path), URL(fileURLWithPath: stays), identity: open.identity) else {
                    return Task.isCancelled ? .stopped(item) : .noCopyLeft(item, copy)
                }
            }
            let trashed: String
            do {
                let size = item.allocated > 0 ? item.allocated : open.size
                trashed = try RecycleBin(for: path).take(open, from: path, size: size)
            } catch {
                // It could be opened for moving, so "denied" here means a file inside it is open.
                let isOpen = (error as? WindowsError).map { $0.isInUse || $0.isDenied } ?? false
                return .failed(item.url, message: isOpen ? Self.inUse : error.localizedDescription)
            }
            let entry = JournalEntry(
                batch: batch, date: Date(), originalPath: path, trashedPath: trashed, identity: open.identity, allocated: item.allocated,
                restored: false, agent: origin?.agent, reason: origin?.reasons[item.url]
            )
            do {
                try TrashJournal.append(entry, to: journal)
            } catch {
                journalError = "The undo journal could not be written, so nothing more was moved."
            }
            return .trashed(original: item.url, trashedTo: URL(fileURLWithPath: trashed))
        }
        var outcomes: [Int: TrashOutcome] = [:]
        for index in items.indices where items[index].requiresCopy == nil { outcomes[index] = move(items[index]) }
        // Last, so a copy stays when the batch took the file that was to stay. The lock is held until it has moved: without
        // it, a second macontrol that keeps this file and takes the other one compares them while both are still there.
        let turn = journalURL.deletingLastPathComponent().appendingPathComponent("copies.lock")
        // It waits ten seconds, and once: the others would wait as long.
        var isTurnMissed = false
        for index in items.indices where items[index].requiresCopy != nil {
            guard !Task.isCancelled else { outcomes[index] = .stopped(items[index]); continue }
            guard !isTurnMissed, let lock = try? FileLock(turn) else {
                isTurnMissed = true
                outcomes[index] = Task.isCancelled ? .stopped(items[index]) : .noTurn(items[index])
                continue
            }
            outcomes[index] = move(items[index])
            withExtendedLifetime(lock) {}
        }
        return TrashReport(batch: batch, outcomes: items.indices.compactMap { outcomes[$0] })
    }

    static let inUse = "Something in it is open in another program. Close that program and try again."

    /// Moves a batch back where it came from, newest first. An item is restored only if it is still in the Recycle Bin as
    /// the same object and nothing has taken its original path since.
    public func undo(batch: UUID) -> [RestoreOutcome] {
        let journal = TrashJournal(url: journalURL)
        let pending = journal.entries().filter { $0.batch == batch && !$0.restored && !$0.isPermanent }
        guard !pending.isEmpty else { return [] }
        guard let handle = try? journal.openForAppending() else {
            return pending.map { .failed(URL(fileURLWithPath: $0.originalPath), message: "The undo journal could not be opened.") }
        }
        defer { try? handle.close() }
        return pending.map { entry in
            let original = URL(fileURLWithPath: entry.originalPath)
            do throws(RecycleBin.PutBackProblem) {
                try RecycleBin.putBack(entry.trashedPath ?? "", to: entry.originalPath, identity: entry.identity)
            } catch {
                return .failed(original, message: error.words)
            }
            var record = entry
            record.date = Date()
            record.restored = true
            // The item is back either way; a lost line only leaves History showing it in the Recycle Bin.
            try? TrashJournal.append(record, to: handle)
            return .restored(original)
        }
    }

    /// Every journaled move, newest first.
    public func history() -> [JournalEntry] {
        TrashJournal(url: journalURL).entries()
    }
}

/// macontrol never asks for administrator rights on Windows: without cases, there can be no launcher.
public enum PrivilegedLauncher: Sendable {}

/// Local snapshots are Time Machine's.
public enum RestorePoint {
    public static func create() async throws -> String { throw CocoaError(.featureUnsupported) }
}

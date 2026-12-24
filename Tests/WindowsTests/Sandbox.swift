import AgentKit
import Cleaner
import Foundation
import MacontrolCore
import Safety
import ScanEngine

/// A new folder under the real home, with files of its own, gone when the test is. Nothing else is ever touched, apart
/// from the Recycle Bin, where the same files go and come back.
final class Sandbox {
    /// Real, as Windows spells it: `C:/Users/…`.
    let home: URL
    var journal: URL { home.appendingPathComponent("AppData/Local/Macontrol/trash-journal.jsonl") }
    var trash: TrashService { TrashService(journalURL: journal, home: home) }

    init() throws {
        let made = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("macontrol tests \(UUID().uuidString.prefix(8))")
        try FileManager.default.createDirectory(at: made, withIntermediateDirectories: true)
        home = URL(fileURLWithPath: try WindowsFile(made.path, followingLinks: true).path())
    }

    deinit { try? FileManager.default.removeItem(at: home) }

    @discardableResult
    func file(_ path: String, size: Int = 10_000) throws -> URL {
        let url = home.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data((0..<size).map { UInt8(truncatingIfNeeded: $0 &* 31) }).write(to: url)
        return url
    }

    func service() throws -> AgentService {
        let home = home, journal = journal
        return AgentService(
            store: SessionStore(folder: home.appendingPathComponent("AppData/Local/Macontrol/sessions")), cleaner: Cleaner(catalog: try .bundled(), home: home),
            trash: trash, rulesURL: home.appendingPathComponent("AppData/Local/Macontrol/rules.txt"), home: home,
            refusal: { ProtectedPaths.refusal(for: $0, home: home, cloudConfirmed: false) }
        )
    }
}

extension URL {
    var exists: Bool { (try? WindowsFile(path)) != nil }
}

extension TrashOutcome {
    var isMoved: Bool { if case .trashed = self { true } else { false } }
}

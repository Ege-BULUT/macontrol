import Foundation
import MacontrolCore
@testable import Safety
import Testing
import TestSupport

/// The last copy of a file never goes (`TrashItem.requiresCopy`).
@Suite struct DuplicateRemovalTests {
    let fixture: TrashFixture

    init() throws { fixture = try TrashFixture() }

    func file(_ path: String, _ text: String = "the same bytes") throws -> URL {
        let url = try fixture.tmp.file("home/Documents/" + path)
        try Data(text.utf8).write(to: url)
        return url
    }

    func item(_ url: URL, copyOf copy: URL) -> TrashItem {
        TrashItem(url: url, expectedIdentity: FileIdentity(url: url), requiresCopy: copy)
    }

    @Test func aDuplicateGoesWhileItsCopyStays() async throws {
        let kept = try file("a.pdf"), extra = try file("a copy.pdf")
        let report = await fixture.service().moveToTrash([item(extra, copyOf: kept)])
        #expect(report.outcomes.first?.trashedTo != nil)
        #expect(FileManager.default.fileExists(atPath: kept.path))
    }

    /// Without the check: the user edits the file that stays after the scan, and the untouched version goes.
    @Test(arguments: [DeletionMode.trash, .permanent])
    func staysWhenTheOtherFileChangedSinceTheScan(mode: DeletionMode) async throws {
        let kept = try file("a.pdf"), extra = try file("a copy.pdf")
        try Data("the same bytez".utf8).write(to: kept)
        let report = await fixture.guardedService().remove([item(extra, copyOf: kept)], mode: mode)
        #expect(report.outcomes == [.noCopyLeft(item(extra, copyOf: kept), kept)])
        #expect(FileManager.default.fileExists(atPath: extra.path) && fixture.backendCalls.isEmpty)
    }

    /// Without the check: each names the other as the one that stays, and both go.
    @Test func twoCopiesThatNameEachOtherLeaveOne() async throws {
        let one = try file("one.pdf"), two = try file("two.pdf")
        let report = await fixture.service().moveToTrash([item(one, copyOf: two), item(two, copyOf: one)])
        #expect(report.outcomes.count { $0.trashedTo != nil } == 1)
        #expect([one, two].count { FileManager.default.fileExists(atPath: $0.path) } == 1)
    }

    /// Without the order: the duplicate lies less deep, goes while its copy is there, and then the folder with the copy goes.
    @Test func staysWhenTheSameBatchTakesTheFileThatWasToStay() async throws {
        let kept = try file("deep/down/a.pdf"), extra = try file("a.pdf")
        let folder = TrashItem(url: kept.deletingLastPathComponent(), expectedIdentity: nil)
        let report = await fixture.service().moveToTrash([item(extra, copyOf: kept), folder])
        #expect(report.outcomes.map { $0.trashedTo != nil } == [false, true])
        #expect(FileManager.default.fileExists(atPath: extra.path))
    }

    /// Without the check: the administrator helper, which does not compare files, takes what this service refused.
    @Test func aDuplicateNeverGoesToTheAdministratorHelper() async throws {
        let kept = try file("a.pdf"), extra = try file("closed/a.pdf"), other = try file("closed/other.pdf")
        let closed = extra.deletingLastPathComponent()
        chmod(closed.path, 0o555)
        defer { chmod(closed.path, 0o755) }
        let answered = "The helper was asked."
        let service = fixture.guardedService(route: { items, _, _, _, _, _, _ in (items.map { .failed($0.url, message: answered) }, [:]) })
        let launcher = PrivilegedLauncher(helperURL: fixture.home) { _, _, _, _ in throw CancellationError() }
        let report = await service.remove([item(extra, copyOf: kept), TrashItem(url: other, expectedIdentity: nil)], mode: .permanent, administrator: launcher)
        #expect(report.outcomes == [.refused(extra, .needsAdministrator), .failed(other, message: answered)])
        #expect(FileManager.default.fileExists(atPath: extra.path))
    }

    /// Without the check: a second path to the same file, through a linked folder, passes for a copy, and the only one goes.
    @Test func theSameFileOnAnotherPathIsNoCopy() async throws {
        let only = try file("folder/a.pdf")
        try fixture.tmp.symlink("home/Documents/again", to: only.deletingLastPathComponent().path)
        let again = fixture.home.appendingPathComponent("Documents/again/a.pdf")
        let report = await fixture.service().moveToTrash([item(only, copyOf: again)])
        #expect(report.outcomes.first?.trashedTo == nil)
        #expect(FileManager.default.fileExists(atPath: only.path))
    }
}

import Foundation
import MacontrolCore
import os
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

    /// Without the check: a file that already lies in the Trash counts as the one that stays, and the next emptying takes the
    /// last copy.
    @Test func aCopyInTheTrashDoesNotStay() async throws {
        let only = try file("a.pdf"), trashed = try fixture.tmp.file("home/.Trash/a.pdf")
        try Data("the same bytes".utf8).write(to: trashed)
        try fixture.tmp.symlink("home/Documents/bin", to: trashed.deletingLastPathComponent().path)
        for copy in [trashed, fixture.home.appendingPathComponent("Documents/bin/a.pdf")] {
            let report = await fixture.service().moveToTrash([item(only, copyOf: copy)])
            #expect(report.outcomes == [.noCopyLeft(item(only, copyOf: copy), copy)])
        }
        #expect(FileManager.default.fileExists(atPath: only.path))
        #expect(TrashItem.isInTrash("/Volumes/USB/.Trashes/501/a") && TrashItem.isInTrash("C:/$Recycle.Bin/S-1/$R1.pdf") && !TrashItem.isInTrash("/Users/me/Trash notes/a"))
    }

    /// Without the lock: a second macontrol that keeps the opposite file compares while the first one moves, and both go.
    @Test func twoMacontrolsWithOppositeChoicesLeaveOne() async throws {
        let one = try file("one.pdf"), two = try file("two.pdf"), fixture = fixture
        let second = item(one, copyOf: two), other = fixture.service()
        let both = OSAllocatedUnfairLock<Task<TrashReport, Never>?>(initialState: nil)
        let first = TrashService(journalURL: fixture.journal, backend: TrashBackend { url in
            let done = DispatchSemaphore(value: 0)
            let task = Task.detached {
                defer { done.signal() }
                return await other.moveToTrash([second])
            }
            both.withLock { $0 = task }
            // Time enough for the other one to finish, if nothing holds it.
            _ = done.wait(timeout: .now() + 0.5)
            let place = fixture.trash.appendingPathComponent("first.pdf")
            try FileManager.default.moveItem(at: url, to: place)
            return place
        }, home: fixture.home)
        #expect(await first.moveToTrash([item(two, copyOf: one)]).outcomes.first?.trashedTo != nil)
        let answer = await both.withLock { $0 }?.value
        #expect(answer?.outcomes == [.noCopyLeft(second, two)])
        #expect(FileManager.default.fileExists(atPath: one.path) && !FileManager.default.fileExists(atPath: two.path))
    }

    /// Without the order: the copy goes while the other file is still there, and then the helper takes that one.
    @Test func staysWhenTheAdministratorHelperTakesTheFileThatWasToStay() async throws {
        let kept = try file("closed/a.pdf"), extra = try file("a.pdf"), closed = kept.deletingLastPathComponent()
        chmod(closed.path, 0o555)
        defer { chmod(closed.path, 0o755) }
        let service = fixture.guardedService(route: { items, _, _, _, _, _, _ in
            chmod(closed.path, 0o755)
            for item in items { try? FileManager.default.removeItem(at: item.url) }
            return (items.map { .deleted(original: $0.url) }, [:])
        })
        let launcher = PrivilegedLauncher(helperURL: fixture.home) { _, _, _, _ in throw CancellationError() }
        let report = await service.remove([item(extra, copyOf: kept), TrashItem(url: kept, expectedIdentity: nil)], mode: .permanent, administrator: launcher)
        #expect(report.outcomes == [.noCopyLeft(item(extra, copyOf: kept), kept), .deleted(original: kept)])
        #expect(FileManager.default.fileExists(atPath: extra.path))
    }

    /// Without it: Stop, History and Undo wait for as long as another macontrol compares, which may be for ever on a disk
    /// that does not answer.
    @Test func stopsWaitingForAnotherMacontrol() async throws {
        let kept = try file("a.pdf"), extra = try file("a copy.pdf"), service = fixture.service(), items = [item(extra, copyOf: kept)]
        try FileManager.default.createDirectory(at: fixture.journal.deletingLastPathComponent(), withIntermediateDirectories: true)
        let other = open(fixture.journal.path, O_RDWR | O_CREAT, 0o600)
        defer { close(other) }
        #expect(flock(other, LOCK_EX) == 0)
        let task = Task { await service.moveToTrash(items) }
        try await Task.sleep(for: .milliseconds(200))
        let start = ContinuousClock.now
        task.cancel()
        #expect(await task.value.outcomes == [.stopped(items[0])])
        #expect(ContinuousClock.now - start < .seconds(5) && FileManager.default.fileExists(atPath: extra.path))
    }

    /// Without the check: Stop does nothing until every file has gone.
    @Test func nothingMovesAfterStop() async throws {
        let kept = try file("a.pdf"), extra = try file("a copy.pdf"), service = fixture.service(), items = [item(extra, copyOf: kept)]
        let task = Task {
            while !Task.isCancelled { await Task.yield() }
            return await service.moveToTrash(items)
        }
        task.cancel()
        #expect(await task.value.outcomes == [.stopped(items[0])])
        #expect(FileManager.default.fileExists(atPath: extra.path))
    }

    /// Without the end of the wait: History and Undo hang behind another macontrol that never lets go. Without "once": each file
    /// waits ten seconds more. And when the turn does not come, moving anyway can take the last copy.
    @Test func whoGetsNoTurnMovesNothing() async throws {
        let kept = try file("a.pdf"), extra = [try file("a copy.pdf"), try file("a copy 2.pdf")], items = extra.map { item($0, copyOf: kept) }
        try FileManager.default.createDirectory(at: fixture.journal.deletingLastPathComponent(), withIntermediateDirectories: true)
        let other = open(fixture.journal.path, O_RDWR | O_CREAT, 0o600)
        defer { close(other) }
        try #require(flock(other, LOCK_EX) == 0)
        let start = ContinuousClock.now, report = await fixture.service().moveToTrash(items)
        #expect(report.outcomes == items.map(TrashOutcome.noTurn) && ContinuousClock.now - start < .seconds(19))
        #expect(extra.allSatisfy { FileManager.default.fileExists(atPath: $0.path) })
    }

    /// ExFAT and FAT have no rename that refuses to replace: without the second way, what came from a USB disk can't go back.
    @Test(arguments: ["ExFAT", "MS-DOS FAT32"]) func undoWorksOnAUSBDisk(fileSystem: String) async throws {
        let disk = try fixture.attachDiskImage(fileSystem, at: "usb", megabytes: 60), service = fixture.service()
        let urls = ["a.pdf", "b.pdf"].map(disk.appendingPathComponent)
        for url in urls { try Data("bytes".utf8).write(to: url) }
        let report = await service.moveToTrash(urls.map { TrashItem(url: $0, expectedIdentity: FileIdentity(url: $0)) })
        #expect(report.outcomes.count { $0.trashedTo != nil } == 2)
        // Something new has the place of one: it is not replaced.
        try Data("new".utf8).write(to: urls[1])
        let back = await service.undo(batch: report.batch)
        #expect(Set(back) == [.restored(urls[0]), .failed(urls[1], message: "Something else is at its original location now.")])
        #expect(try Data(contentsOf: urls[1]) == Data("new".utf8))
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

    /// Without it: the copy in the bin of a network disk, or of a USB disk that was in a computer with Linux, counts as the one
    /// that stays, and the next emptying takes the last one.
    @Test(arguments: ["#recycle", "@Recycle", ".recycle", ".Trash-1000/files", "$RECYCLE.BIN/S-1"]) func aCopyInAnotherSystemsBinDoesNotStay(bin: String) async throws {
        let only = try file("photo.jpg"), binned = try file("\(bin)/photo.jpg")
        #expect(await fixture.service().moveToTrash([item(only, copyOf: binned)]).outcomes == [.noCopyLeft(item(only, copyOf: binned), binned)])
        #expect(FileManager.default.fileExists(atPath: only.path))
    }

    /// Without it: the file that was to stay goes while the copy moves, as when both are one file on a share that is mounted
    /// twice, and the only one left is in the Trash.
    @Test func putsTheCopyBackWhenTheOtherOneIsGone() async throws {
        let one = try file("one.jpg"), two = try file("two.jpg"), fixture = fixture
        let service = TrashService(journalURL: fixture.journal, backend: TrashBackend { url in
            let place = fixture.trash.appendingPathComponent("one.jpg")
            try FileManager.default.moveItem(at: url, to: place)
            try FileManager.default.removeItem(at: two)
            return place
        }, home: fixture.home)
        #expect(await service.moveToTrash([item(one, copyOf: two)]).outcomes == [.refused(one, .identityChanged)])
        #expect(FileManager.default.fileExists(atPath: one.path))
    }

    /// Without it: ExFAT and FAT refuse the rename that never replaces, and the copy stays in the Trash.
    @Test(arguments: ["ExFAT", "MS-DOS FAT32"]) func putsTheCopyBackOnAUSBDiskToo(fileSystem: String) async throws {
        let disk = try fixture.attachDiskImage(fileSystem, at: "usb", megabytes: 60), fixture = fixture
        let one = disk.appendingPathComponent("one.jpg"), two = disk.appendingPathComponent("two.jpg")
        for url in [one, two] { try Data("bytes".utf8).write(to: url) }
        let service = TrashService(journalURL: fixture.journal, backend: TrashBackend { url in
            let folder = disk.appendingPathComponent(".Trashes/501"), place = folder.appendingPathComponent("one.jpg")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.moveItem(at: url, to: place)
            try FileManager.default.removeItem(at: two)
            return place
        }, home: fixture.home)
        #expect(await service.moveToTrash([item(one, copyOf: two)]).outcomes == [.refused(one, .identityChanged)])
        #expect(FileManager.default.fileExists(atPath: one.path))
    }
}

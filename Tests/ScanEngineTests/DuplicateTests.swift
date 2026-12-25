import Foundation
@testable import MacontrolCore
@testable import ScanEngine
import Testing
import TestSupport

@Suite struct DuplicateTests {
    let tmp: TemporaryDirectory

    init() throws { tmp = try TemporaryDirectory() }

    /// A file of `size` bytes that differ from place to place, with `mark` written at `offset`.
    @discardableResult
    func file(_ path: String, size: Int = 300_000, mark: String = "", at offset: Int = 0) throws -> URL {
        var data = Data((0..<size).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ $0 >> 8) })
        data.replaceSubrange(offset..<offset + mark.utf8.count, with: Data(mark.utf8))
        let url = try tmp.file(path)
        try data.write(to: url)
        return url
    }

    func names(_ scan: DuplicateScan) -> [[String]] {
        scan.groups.map { $0.files.map { String($0.url.path.dropFirst(tmp.url.path.count + 1)) } }
    }

    @Test func groupsFilesWithTheSameBytes() async throws {
        try file("Documents/report.pdf")
        try file("Downloads/report (1).pdf")
        try file("Desktop/other name.bin")
        try file("Documents/longer.pdf", size: 300_001)
        try file("Documents/small.txt", size: 50)
        try file("Downloads/small.txt", size: 50)

        let scan = try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000)

        #expect(names(scan).map(Set.init) == [["Documents/report.pdf", "Downloads/report (1).pdf", "Desktop/other name.bin"]])
        #expect(scan.unread == 0)
        #expect(scan.groups[0].size == 300_000)
    }

    /// Same length, same start and same end: only reading everything tells them apart.
    @Test func aDifferenceInTheMiddleCounts() async throws {
        try file("a.mov")
        try file("b.mov", mark: "x", at: 150_000)
        try file("c.mov", mark: "x", at: 299_999)
        #expect(try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000).groups.isEmpty)
    }

    @Test func leavesOutWhatBelongsTogether() async throws {
        try file("one.dat")
        try file("App.app/Contents/one.dat")
        try file(".hidden/one.dat")
        try file("project/.git/HEAD", size: 10)
        try file("project/assets/one.dat")
        try file("web/node_modules/lib/one.dat")
        try file("tools/Caches/one.dat")
        try file("tools/one.dylib")
        try file("kit/Some.framework/Versions/A/Some")
        try file("film/Cut.fcpbundle/one.dat")
        try file("venv/lib/python3.12/site-packages/one.dat")
        try file("tools/libone.so.1.2")
        try file("backup/Library/Preferences/one.dat")
        try file("backup/Library/Application Support/list", size: 10)
        try file("game/game.exe", size: 2000)
        try file("game/engine.dll", size: 2000)
        try file("game/data/one.dat")
        try tmp.symlink("link.dat", to: tmp.url.appendingPathComponent("one.dat").path)
        #expect(try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000).groups.isEmpty)
    }

    /// The bug it catches: a scan of the whole disk offers the parts of programs.
    @Test func leavesOutWhereProgramsAre() async throws {
        try file("in/Programs/one.dat")
        try file("in/two.dat")
        let tree = try await Fixtures.scanTree(tmp.url.appendingPathComponent("in"))
        #expect(ScanEngine.candidates(in: tree, minimumSize: 1000, programs: []).files.count == 2)
        // The same folder under another spelling.
        let programs = tmp.url.appendingPathComponent("in/../in/Programs")
        #expect(ScanEngine.candidates(in: tree, minimumSize: 1000, programs: [programs]).files.map(tree.name(of:)) == ["two.dat"])
    }

    /// Without the exception, one loose library hides everything a person downloaded.
    @Test func downloadsWithAnInstallerAndALibraryIsNoProgram() async throws {
        for path in ["Downloads/setup.exe", "Downloads/setup (1).exe", "Downloads/library.dll"] { try file(path) }
        #expect(try await names(ScanEngine().duplicates(in: tmp.url, minimumSize: 1000)) == [["Downloads/setup.exe", "Downloads/setup (1).exe"]])
    }

    /// Taking away one name of a file frees nothing.
    @Test func aSecondNameIsNotACopy() async throws {
        try file("one.dat")
        try tmp.hardLink("two.dat", to: "one.dat")
        #expect(try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000).groups.isEmpty)
        // One that also has a name somewhere else is no better, though a real copy lies next to it.
        try file("in/three.dat", size: 200_000)
        try file("in/four.dat", size: 200_000)
        try tmp.hardLink("elsewhere/three.dat", to: "in/three.dat")
        #expect(try await ScanEngine().duplicates(in: tmp.url.appendingPathComponent("in"), minimumSize: 1000).groups.isEmpty)
    }

    /// It is longer in the scan than its bytes are, because the scan counts both parts. Without the check it counts as
    /// "could not be read".
    @Test func aFileWithAResourceForkIsNeitherACopyNorUnread() async throws {
        for name in ["one.dat", "two.dat"] {
            let path = try file(name).path
            try #require(setxattr(path, XATTR_RESOURCEFORK_NAME, "abc", 3, 0, 0) == 0)
        }
        #expect(try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000) == DuplicateScan(groups: [], unread: 0, unreadFolders: 0))
    }

    @Test func aFileThatCannotBeReadIsCountedNotGrouped() async throws {
        try file("one.dat")
        let locked = try file("two.dat")
        chmod(locked.path, 0)
        let scan = try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000)
        #expect(scan == DuplicateScan(groups: [], unread: 1, unreadFolders: 0))
    }

    /// Without the count: "No copies" for a folder nobody looked into.
    @Test func aFolderThatCannotBeReadIsCounted() async throws {
        try file("one.dat")
        let locked = try file("closed/two.dat").deletingLastPathComponent()
        chmod(locked.path, 0)
        defer { chmod(locked.path, 0o700) }
        let scan = try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000)
        #expect(scan == DuplicateScan(groups: [], unread: 0, unreadFolders: 1))
        #expect(scan.unreadNote?.contains("1 folder") == true)
    }

    @Test func suggestsTheFiledOriginal() async throws {
        try file("Downloads/a.pdf")
        try file("Documents/a copy.pdf")
        try file("Documents/z.pdf")
        #expect(try await names(ScanEngine().duplicates(in: tmp.url, minimumSize: 1000)) == [["Documents/z.pdf", "Documents/a copy.pdf", "Downloads/a.pdf"]])
    }

    /// "The-Copyright-Act" is not named as a copy, so the older file does not have to give way to a scan's number.
    @Test func onlyAWholeWordNamesACopy() {
        func file(_ name: String, _ created: Double) -> DuplicateFile {
            DuplicateFile(url: URL(fileURLWithPath: "/d/\(name).pdf"), identity: FileIdentity(device: 1, inode: UInt64(created)), allocated: 1, created: Date(timeIntervalSince1970: created))
        }
        #expect(ScanEngine.isBetterToKeep(file("The-Copyright-Act", 1), file("scan0001", 2)))
        for name in ["act copy", "act copy 2", "act - Copy (3)", "act_kopya", "act (1)", "act 2"] { #expect(!ScanEngine.isBetterToKeep(file(name, 1), file("act", 2)), "\(name)") }
    }

    /// Without the check: "exact copies", though one of them holds a second part that goes with it. A pipe in the place of a
    /// file must not hold the caller either.
    @Test(.timeLimit(.minutes(1))) func aSecondPartOrAPipeIsNoCopy() throws {
        let one = try file("one.dat"), two = try file("two.dat"), pipe = tmp.url.appendingPathComponent("pipe")
        try #require(mkfifo(pipe.path, 0o600) == 0)
        #expect(FileBytes.areCopies(one, two) && !FileBytes.areCopies(one, pipe) && !FileBytes.areCopies(pipe, one))
        try #require(setxattr(one.path, XATTR_RESOURCEFORK_NAME, "abc", 3, 0, 0) == 0)
        #expect(!FileBytes.areCopies(one, two) && !FileBytes.areCopies(two, one))
    }

    @Test func areCopiesReadsEveryByteAndNeedsTwoFiles() async throws {
        let step = 1 << 20
        let one = try file("one.dat", size: step * 2 + 10), two = try file("two.dat", size: step * 2 + 10)
        #expect(FileBytes.areCopies(one, two))
        #expect(!FileBytes.areCopies(one, one))
        #expect(!FileBytes.areCopies(one, try tmp.hardLink("name.dat", to: "one.dat")))
        #expect(!FileBytes.areCopies(one, try tmp.symlink("link.dat", to: two.path)))
        #expect(!FileBytes.areCopies(one, tmp.url.appendingPathComponent("missing.dat")))
        #expect(!FileBytes.areCopies(one, try file("last.dat", size: step * 2 + 10, mark: "x", at: step * 2 + 9)))
        #expect(FileBytes.areCopies(try tmp.file("empty"), try tmp.file("empty too")))
        #expect(FileBytes.areCopies(one, two, identity: FileIdentity(url: one)))
        #expect(!FileBytes.areCopies(one, two, identity: FileIdentity(url: two)))
    }

    @Test func aFileThatChangedOrLeftIsNotStillThere() throws {
        let url = try file("one.dat"), untouched = try #require(FileBytes(url))
        #expect(untouched.isStill(at: url))
        let writer = try FileHandle(forWritingTo: url)
        try writer.write(contentsOf: Data([1]))
        try writer.close()
        #expect(!untouched.isStill(at: url), "written to")
        let moved = try #require(FileBytes(url))
        try FileManager.default.moveItem(at: url, to: tmp.url.appendingPathComponent("two.dat"))
        #expect(!moved.isStill(at: url), "gone")
        try file("one.dat")
        #expect(!moved.isStill(at: url), "another file in its place")
    }

    /// Without the last look: one of them is deleted or replaced while both are read, an open file can still be read to
    /// its end, and the only copy left goes as well.
    @Test(arguments: [0, 1]) func aFileThatChangesDuringTheComparisonIsNoCopy(which: Int) throws {
        func files() throws -> [URL] { try [file("one.dat"), file("two.dat")] }
        let one = try files()
        #expect(FileBytes.areCopies(one[0], one[1], identity: nil) {})
        #expect(!FileBytes.areCopies(one[0], one[1], identity: nil) { try? FileManager.default.removeItem(at: one[which]) })
        let other = try files()
        #expect(!FileBytes.areCopies(other[0], other[1], identity: nil) { try? Data(contentsOf: other[which]).write(to: other[which], options: .atomic) })
    }

    /// Without it: Stop waits until two huge files are compared, and then the copy goes after all.
    @Test func aStoppedComparisonProvesNothing() async throws {
        let one = try file("one.dat"), two = try file("two.dat")
        let answer = await Task { FileBytes.areCopies(one, two, identity: nil) { withUnsafeCurrentTask { $0?.cancel() } } }.value
        #expect(!answer)
    }

    /// Without giving it back: a thread that the scan borrowed never opens a file from iCloud again, whatever it does next.
    @Test func aBorrowedThreadMayFetchFromTheCloudAgain() {
        func policy() -> Int32 { getiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_THREAD) }
        let before = policy(), restore = prepareSharedThread()
        #expect(policy() == IOPOL_MATERIALIZE_DATALESS_FILES_OFF)
        restore()
        #expect(policy() == before)
    }

    /// Without it: the file in the bin of a network disk sorts first, is suggested as the one that stays, and the real one goes.
    @Test(arguments: ["#recycle", "@Recycle", "$RECYCLE.BIN/S-1-5-21"]) func leavesOutTheBinOfAnotherSystem(bin: String) async throws {
        try file("\(bin)/photo.jpg")
        try file("Photos/photo.jpg")
        #expect(try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000).groups.isEmpty)
    }

    /// Without it: every file under `~/Dropbox`, which is a link, is refused with "it changed since the scan".
    @Test func namesFilesByTheirRealPath() async throws {
        try file("real/a.dat")
        try file("real/b.dat")
        let link = try tmp.symlink("link", to: tmp.url.appendingPathComponent("real").path)
        #expect(try await names(ScanEngine().duplicates(in: link, minimumSize: 1000)).map(Set.init) == [["real/a.dat", "real/b.dat"]])
    }
}

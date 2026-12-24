import Foundation
import MacontrolCore
import ScanEngine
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
        try tmp.symlink("link.dat", to: tmp.url.appendingPathComponent("one.dat").path)
        #expect(try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000).groups.isEmpty)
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
        #expect(try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000) == DuplicateScan(groups: [], unread: 0))
    }

    @Test func aFileThatCannotBeReadIsCountedNotGrouped() async throws {
        try file("one.dat")
        let locked = try file("two.dat")
        chmod(locked.path, 0)
        let scan = try await ScanEngine().duplicates(in: tmp.url, minimumSize: 1000)
        #expect(scan == DuplicateScan(groups: [], unread: 1))
    }

    @Test func suggestsTheFiledOriginal() async throws {
        try file("Downloads/a.pdf")
        try file("Documents/a copy.pdf")
        try file("Documents/z.pdf")
        #expect(try await names(ScanEngine().duplicates(in: tmp.url, minimumSize: 1000)) == [["Documents/z.pdf", "Documents/a copy.pdf", "Downloads/a.pdf"]])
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

    /// Without the last look: the file that stays is deleted while both are read, an open file can still be read to its
    /// end, and the other one goes as well.
    @Test func aFileDeletedDuringTheComparisonIsNoCopy() throws {
        let files = try ["one.bin", "two.bin"].map { name in
            let url = try tmp.file(name)
            // All holes, so it takes no space, and reading it takes long enough.
            try #require(truncate(url.path, 2_000_000_000) == 0)
            return url
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(20)) { try? FileManager.default.removeItem(at: files[1]) }
        #expect(!FileBytes.areCopies(files[0], files[1]))
    }
}

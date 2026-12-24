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
    }
}

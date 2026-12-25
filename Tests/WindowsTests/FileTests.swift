import Foundation
import MacontrolCore
@testable import Safety
import ScanEngine
import Testing
import WinSDK

@Suite struct FileTests {
    private func tree(_ url: URL) async throws -> ScanTree {
        for try await event in ScanEngine().scan(url) { if case .completed(let tree) = event { return tree } }
        throw CocoaError(.fileReadUnknown)
    }

    /// Fails if a link is followed, a hard link is charged twice, or a name is lost.
    @Test func aScanCountsEveryFileOnce() async throws {
        let box = try Sandbox()
        try box.file("a/one.bin", size: 100_000)
        try box.file("a/deep/ışık 🌙.bin", size: 50_000)
        try box.file("b/two.bin", size: 30_000)
        let linked = (box.home.path + "/b/same.bin").windowsPath.withCString(encodedAs: UTF16.self) { new in
            (box.home.path + "/a/one.bin").windowsPath.withCString(encodedAs: UTF16.self) { CreateHardLinkW(new, $0, nil) }
        }
        try #require(linked)
        try FileManager.default.createSymbolicLink(at: box.home.appendingPathComponent("b/loop"), withDestinationURL: box.home)
        let tree = try await tree(box.home)
        let names = tree.children(of: 0).map { tree.name(of: $0) }
        #expect(Set(names) == ["a", "b"])
        var all: [String: NodeFlags] = [:]
        func walk(_ node: Int) { for child in tree.children(of: node) { all[tree.name(of: child)] = tree.flags(of: child); walk(child) } }
        walk(0)
        #expect(Set(all.keys) == ["a", "b", "one.bin", "deep", "ışık 🌙.bin", "two.bin", "same.bin", "loop"])
        #expect(all["loop"]?.contains(.symlink) == true && all["loop"]?.contains(.directory) == false)
        #expect(all["one.bin"]?.contains(.hardLinked) == true && all["same.bin"]?.contains(.hardLinked) == true)
        let total = tree.allocatedSize(of: 0)
        #expect(total >= 180_000 && total < 230_000, "\(total)")
        let measured = try await ScanEngine().measure(box.home)
        #expect(measured.allocated == total)
        #expect(measured.fileCount == 5 && !measured.isIncomplete)
        #expect(abs(measured.newestModification?.timeIntervalSinceNow ?? 999) < 120)
        // One of the two names frees nothing; both do.
        let one = try await ScanEngine().reclaimable([box.home.appendingPathComponent("a")])
        #expect(one.sharedElsewhere >= 100_000 && one.freesNow >= 50_000 && one.freesNow < 60_000, "\(one)")
        let both = try await ScanEngine().reclaimable([box.home.appendingPathComponent("a"), box.home.appendingPathComponent("b")])
        #expect(both.freesNow == total)
    }

    @Test func aDeepPathIsReadAndMoved() async throws {
        let box = try Sandbox()
        var folder = box.home.appendingPathComponent("long").path
        for _ in 0..<12 { folder += "/" + String(repeating: "x", count: 40) }
        try #require(folder.count > 400)
        // Foundation itself stops at 260 characters in places, so step by step.
        var step = box.home.path
        for part in folder.dropFirst(step.count + 1).split(separator: "/") {
            step += "/" + part
            try FileManager.default.createDirectory(atPath: step.windowsPath, withIntermediateDirectories: false)
        }
        // A virus scanner can hold a new file for a moment. Then macontrol refuses, as it should, and the test tries again.
        func patiently(_ work: () async -> Bool) async throws -> Bool {
            for _ in 0..<20 {
                if await work() { return true }
                try await Task.sleep(for: .milliseconds(250))
            }
            return false
        }
        #expect(try await patiently { FileManager.default.createFile(atPath: (folder + "/end.bin").windowsPath, contents: Data(count: 20_000)) })
        let measured = try await ScanEngine().measure(box.home.appendingPathComponent("long"))
        #expect(measured.allocated >= 20_000)
        var report = TrashReport(batch: UUID(), outcomes: [])
        let isMoved = try await patiently {
            report = await box.trash.moveToTrash([TrashItem(url: URL(fileURLWithPath: folder), expectedIdentity: nil, allocated: 20_000)])
            return report.outcomes.first?.isMoved == true
        }
        #expect(isMoved, "\(report.outcomes)")
        #expect(await box.trash.undo(batch: report.batch).count == 1)
        #expect((try? WindowsFile(folder + "/end.bin")) != nil)
    }

    /// Fails, or never ends, if the way up from a file does not stop at the drive.
    @Test func theWayUpEndsAtTheDrive() {
        #expect(URL(fileURLWithPath: "C:/a/b/c.txt").enclosingFolders.map(\.path) == ["C:/a/b", "C:/a"])
        #expect(URL(fileURLWithPath: "C:/").enclosingFolders.isEmpty)
    }

    @Test func theVolumeHasSpaceAndAName() throws {
        let volume = try VolumeSummary.of(Here.startupDisk)
        #expect(volume.capacity > volume.available && volume.available > 0 && volume.name.contains("C:"))
    }

    // MARK: Recycle Bin

    /// What Explorer shows, asked through its own scripting interface: name, and where each item came from.
    private func explorerList() throws -> String {
        let shell = Process(), output = Pipe()
        shell.executableURL = URL(fileURLWithPath: "C:/Windows/System32/WindowsPowerShell/v1.0/powershell.exe")
        shell.arguments = ["-NoProfile", "-Command", "[Console]::OutputEncoding=[Text.Encoding]::UTF8; $b=(New-Object -ComObject Shell.Application).Namespace(10); foreach($i in $b.Items()){ $b.GetDetailsOf($i,0)+'|'+$b.GetDetailsOf($i,1)+'|'+$b.GetDetailsOf($i,2)+'|'+$i.Size }"]
        shell.standardOutput = output
        try shell.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        shell.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }

    @Test func movedItemsAreInTheRecycleBinAndComeBack() async throws {
        let box = try Sandbox(), trash = box.trash
        let file = try box.file("Projects/ışık.txt", size: 30_000)
        try box.file("Projects/build/out/a.o", size: 40_000)
        let folder = box.home.appendingPathComponent("Projects/build")
        let identity = FileIdentity(url: file)
        let report = await trash.remove([TrashItem(url: file, expectedIdentity: identity, allocated: 32_768), TrashItem(url: folder, expectedIdentity: nil, allocated: 40_960)], mode: .trash, origin: RemovalOrigin(agent: "Tester", reasons: [file: "Because"]))
        let moved = report.outcomes.count { $0.isMoved }
        try #require(moved == 2, "\(report.outcomes)")
        #expect(!file.exists && !folder.exists)
        let list = try explorerList()
        for name in ["ışık", "build"] {
            #expect(list.split(separator: "\n").contains { $0.contains(name) && $0.contains(box.home.lastPathComponent + "\\Projects") }, "\(name) in\n\(list)")
        }
        let history = await trash.history()
        #expect(history.count == 2 && history.contains { $0.agent == "Tester" && $0.reason == "Because" })
        let restored = await trash.undo(batch: report.batch)
        #expect(restored.count == 2 && file.exists && folder.appendingPathComponent("out/a.o").exists, "\(restored)")
        #expect(try FileIdentity(url: file) == identity && Data(contentsOf: file).count == 30_000)
        #expect(try !explorerList().contains(box.home.lastPathComponent))
        #expect(await trash.undo(batch: report.batch).isEmpty)
    }

    @Test func undoNeverReplacesAnything() async throws {
        let box = try Sandbox(), trash = box.trash
        let file = try box.file("notes.txt", size: 5_000)
        let report = await trash.moveToTrash([TrashItem(url: file, expectedIdentity: nil, allocated: 8_192)])
        try Data("new".utf8).write(to: file)
        guard case .failed(_, let message)? = await trash.undo(batch: report.batch).first else { Issue.record("it was replaced"); return }
        #expect(try message.contains("Something else") && Data(contentsOf: file) == Data("new".utf8))
        try FileManager.default.removeItem(at: file)
        #expect(await trash.undo(batch: report.batch).count == 1)
        #expect(try Data(contentsOf: file).count == 5_000)
    }

    @Test func anItemThatChangedOrIsOpenStays() async throws {
        let box = try Sandbox(), trash = box.trash
        let other = try box.file("other.txt"), file = try box.file("cache/data.bin")
        let swapped = await trash.moveToTrash([TrashItem(url: file, expectedIdentity: FileIdentity(url: other), allocated: 1)])
        guard case .refused(_, .identityChanged)? = swapped.outcomes.first else { Issue.record("\(swapped.outcomes)"); return }
        // Foundation opens without FILE_SHARE_DELETE or with it; the move must either work whole or change nothing.
        let handle = try FileHandle(forWritingTo: file)
        let report = await trash.moveToTrash([TrashItem(url: box.home.appendingPathComponent("cache"), expectedIdentity: nil, allocated: 1)])
        try handle.close()
        if case .failed(_, let message)? = report.outcomes.first { #expect(message.contains("open in another program") && file.exists) } else { Issue.record("\(report.outcomes)") }
        let permanent = await trash.remove([TrashItem(url: other, expectedIdentity: nil, allocated: 1)], mode: .permanent)
        #expect(permanent.outcomes.allSatisfy { !$0.isMoved } && other.exists)
    }

    // MARK: Protected places

    @Test func windowsAndPersonalPlacesAreRefused() throws {
        let box = try Sandbox(), home = box.home
        for path in ["C:/", "C:/Windows", "C:/Windows/System32/drivers", "c:/WINDOWS/Temp", "C:/Program Files", "C:/Program Files/Git", "C:/ProgramData", "C:/$Recycle.Bin", "C:/Users", "C:/Users/Public", "C:/Users/Default"] {
            // The other accounts are next to the real home, not to the one made up here.
            let reason = ProtectedPaths.refusal(for: URL(fileURLWithPath: path))
            #expect(reason != nil, "\(path)")
        }
        for path in [".ssh/id", "AppData/Roaming/Microsoft/Protect/key", "AppData/Local/Microsoft/Credentials/x"] {
            guard case .protectedLocation? = ProtectedPaths.refusal(for: try box.file(path), home: home) else { Issue.record("\(path)"); continue }
        }
        for path in ["", "Documents", "Desktop", "AppData", "AppData/Local", "AppData/Local/Temp", "AppData/Roaming/Microsoft"] {
            try FileManager.default.createDirectory(at: home.appendingPathComponent(path), withIntermediateDirectories: true)
            guard case .protectedLocation? = ProtectedPaths.refusal(for: home.appendingPathComponent(path), home: home) else { Issue.record("\(path)"); continue }
        }
        #expect(ProtectedPaths.refusal(for: try box.file("Documents/old.zip"), home: home) == nil)
        #expect(ProtectedPaths.refusal(for: try box.file("AppData/Local/npm-cache/_cacache/x"), home: home) == nil)
        #expect(ProtectedPaths.refusal(for: try box.file("OneDrive - Contoso/plan.docx"), home: home) == .needsCloudConfirmation)
        #expect(ProtectedPaths.refusal(for: home.appendingPathComponent("nothing"), home: home) == .missing)
        #expect(ProtectionPolicy(home: home, journal: box.journal).protectedLocation(box.journal.path) != nil)
        // Another way to spell a protected place is the same place.
        let ssh = try box.file(".ssh/id"), spelled = home.path.uppercased() + "/.SSH/ID"
        try FileManager.default.createSymbolicLink(at: home.appendingPathComponent("innocent"), withDestinationURL: ssh.deletingLastPathComponent())
        for path in [spelled, home.path + "/innocent/id", ssh.path + "."] {
            #expect(ProtectedPaths.refusal(for: URL(fileURLWithPath: path), home: home) != nil, "\(path)")
        }
        // The link itself is the user's to remove.
        #expect(ProtectedPaths.refusal(for: home.appendingPathComponent("innocent"), home: home) == nil)
    }
}

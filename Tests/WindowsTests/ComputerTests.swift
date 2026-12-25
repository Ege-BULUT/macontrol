@testable import Cleaner
import Foundation
import MacontrolCore
import Safety
import ScanEngine
import Testing
import WinSDK

/// Duplicates, Startup and Memory on real Windows. The registry tests have a key of their own, gone when they are.
@Suite struct ComputerTests {
    private final class RegistryBox {
        let software = "Software\\macontrol tests \(UUID().uuidString.prefix(8))"
        var run: String { software + #"\Microsoft\Windows\CurrentVersion\Run"# }

        func add(_ name: String, _ command: String, type: DWORD = 1) throws {
            let units = Array(command.utf16) + [0]
            let status = units.withUnsafeBytes { bytes in
                run.withCString(encodedAs: UTF16.self) { key in
                    name.withCString(encodedAs: UTF16.self) { RegSetKeyValueW(HKEY_CURRENT_USER, key, $0, type, bytes.baseAddress, DWORD(bytes.count)) }
                }
            }
            try #require(status == 0)
        }

        /// What Task Manager would read.
        func flag(_ name: String, in list: String) -> [UInt8] {
            var bytes = [UInt8](repeating: 0xFF, count: 32), size = DWORD(bytes.count), type: DWORD = 0
            let status = (software + #"\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\"# + list).withCString(encodedAs: UTF16.self) { key in
                name.withCString(encodedAs: UTF16.self) { RegGetValueW(HKEY_CURRENT_USER, key, $0, DWORD(0xFFFF), &type, &bytes, &size) }
            }
            return status == 0 && type == 3 ? Array(bytes.prefix(Int(size))) : []
        }

        deinit { _ = software.withCString(encodedAs: UTF16.self) { RegDeleteTreeW(HKEY_CURRENT_USER, $0) } }
    }

    /// Fails if the switch changes the entry itself, or if on does not undo off.
    @Test func startupEntriesSwitchBothWays() async throws {
        let box = try Sandbox(), registry = RegistryBox()
        let program = try box.file("My App/run me.exe")
        try box.file("Startup/Notes.lnk")
        try box.file("Startup/desktop.ini")
        try registry.add("Quoted", "\"\(program.path.replacingOccurrences(of: "/", with: "\\"))\" --hidden")
        try registry.add("Gone", #"C:\nowhere at all\old.exe /s"#)
        try registry.add("Expanded", #"%SystemRoot%\explorer.exe"#, type: 2)
        let startup = RegistryStartup(software: registry.software, userFolder: box.home.appendingPathComponent("Startup"), everyonesFolder: nil)

        var items = startup.items()
        #expect(Set(items.map(\.name)) == ["Quoted", "Gone", "Expanded", "Notes"], "\(items)")
        #expect(items.allSatisfy { $0.isOn && $0.control == .user })
        #expect(items.first { $0.name == "Quoted" }?.program == program.path)
        #expect(items.filter(\.isMissing).map(\.name) == ["Gone"])
        #expect(items.first { $0.name == "Gone" }?.program == "C:/nowhere at all/old.exe")

        for item in items { try startup.set(item, false) }
        items = startup.items()
        #expect(items.count == 4 && items.allSatisfy { !$0.isOn }, "\(items)")
        #expect(box.home.appendingPathComponent("Startup/Notes.lnk").exists)
        // The twelve bytes Task Manager writes: 3 for off, then when, which is some time in the last hundred years.
        for flag in [registry.flag("Quoted", in: "Run"), registry.flag("Notes.lnk", in: "StartupFolder")] {
            #expect(flag.count == 12 && flag.first == 3 && flag.last == 1, "\(flag)")
        }
        for item in items { try startup.set(item, true) }
        #expect(startup.items().allSatisfy { $0.isOn })
        #expect(registry.flag("Quoted", in: "Run") == [2] + [UInt8](repeating: 0, count: 11))
    }

    @Test func anEntryThatIsGoneOrForEveryoneIsRefused() throws {
        let registry = RegistryBox(), startup = RegistryStartup(software: registry.software, userFolder: nil, everyonesFolder: nil)
        #expect(throws: StartupProblem.self) {
            try startup.set(StartupItem(id: "user/run/x", name: "x", label: "x", program: nil, when: "", isOn: true, control: .user), false)
        }
        #expect(throws: StartupProblem.self) {
            try startup.set(StartupItem(id: "everyone/run/x", name: "x", label: "x", program: nil, when: "", isOn: true, control: .user), false)
        }
    }

    /// Windows' own list, read only.
    @Test func theRealListIsReadable() {
        let items = RegistryStartup().items()
        #expect(Set(items.map(\.id)).count == items.count)
    }

    @Test func aProgramIsFoundInItsCommandLine() {
        let files: Set<String> = ["C:/Program Files/A b/c.exe", "C:/x.exe"]
        func program(_ command: String) -> String { RegistryStartup.program(of: command) { files.contains($0) } }
        #expect(program(#""C:\Some Where\d.exe" -x "y""#) == "C:/Some Where/d.exe")
        #expect(program(#"C:\Program Files\A b\c.exe /tray"#) == "C:/Program Files/A b/c.exe")
        #expect(program(#"C:\x"#) == "C:/x.exe")
        #expect(program(#"C:\Old App\gone.EXE /s"#) == "C:/Old App/gone.EXE")
        #expect(program("rundll32 a.dll,Run") == "rundll32")
    }

    @Test func memoryIsRead() throws {
        let reading = try #require(MemoryReading.current())
        #expect(reading.total > 1_000_000_000 && reading.available > 0 && reading.used > 0)
        let programs = ProgramMemory.current(), own = Int32(bitPattern: GetCurrentProcessId())
        let this = try #require(programs.first { $0.processes.contains(own) }, "\(programs.count) programs")
        #expect(this.bytes > 1_000_000 && this.id.contains("/"))
        #expect(OpenWindows.isRunning(own) && !OpenWindows.isRunning(-4))
        #expect(!OpenWindows.closable().contains(own))
    }

    /// Fails if copies are not found, or if a file goes whose copy has changed.
    @Test func copiesAreFoundAndTheLastOneStays() async throws {
        let box = try Sandbox()
        let one = try box.file("a/one.bin", size: 1_500_000), two = try box.file("b/two.bin", size: 1_500_000), three = try box.file("c/three.bin", size: 1_500_000)
        var other = try Data(contentsOf: three)
        other[1_400_000] ^= 1
        try other.write(to: box.home.appendingPathComponent("c/other.bin"))
        let scan = try await ScanEngine().duplicates(in: box.home)
        #expect(scan.groups.map { Set($0.files.map(\.url.path)) } == [[one.path, two.path, three.path]], "\(scan)")

        let files = try #require(scan.groups.first).files
        func item(_ file: DuplicateFile) -> TrashItem { TrashItem(url: file.url, expectedIdentity: file.identity, allocated: file.allocated, requiresCopy: files[0].url) }
        let moved = await box.trash.moveToTrash([item(files[1])])
        #expect(moved.outcomes.allSatisfy(\.isMoved) && !files[1].url.exists)
        try other.write(to: files[0].url)
        let refused = await box.trash.moveToTrash([item(files[2])])
        #expect(!refused.outcomes.contains { $0.isMoved } && files[2].url.exists)
        #expect(await box.trash.undo(batch: moved.batch).count == 1)
    }

    /// Adds a stream beside the file's bytes, as Explorer and some other programs do.
    private func addStream(_ name: String, to file: URL) throws {
        let opened = (file.path + ":" + name).windowsPath.withCString(encodedAs: UTF16.self) { CreateFileW($0, 0x4000_0000, 0, nil, 2, 0x80, nil) }
        let stream = try #require(opened)
        try #require(stream != INVALID_HANDLE_VALUE, "\(WindowsError())")
        defer { CloseHandle(stream) }
        var count: DWORD = 0
        WriteFile(stream, [1, 2, 3] as [UInt8], 3, &count, nil)
        #expect(count == 3)
    }

    /// Without the look at streams: what lies beside the bytes goes with a file that counts as an exact copy. Without the
    /// exception: nothing from the internet ever has a copy, because Windows marks each download with a stream.
    @Test func aFileWithAnotherStreamIsNoCopy() async throws {
        let box = try Sandbox(), one = try box.file("in/one.bin", size: 1_500_000), two = try box.file("in/two.bin", size: 1_500_000)
        try addStream("Zone.Identifier", to: two)
        #expect(try WindowsFile(two.path).streams()?.count == 2)
        let files = try #require(try await ScanEngine().duplicates(in: box.home.appendingPathComponent("in")).groups.first).files
        #expect(files.count == 2 && files.allSatisfy { $0.created != nil })
        func move() async -> TrashReport { await box.trash.moveToTrash([TrashItem(url: two, expectedIdentity: FileIdentity(url: two), requiresCopy: one)]) }
        let moved = await move()
        #expect(moved.outcomes.first?.isMoved == true, "\(moved.outcomes)")
        #expect(await box.trash.undo(batch: moved.batch).count == 1)

        try addStream("note", to: two)
        #expect(await move().outcomes.first?.isMoved == false && two.exists)
        #expect(try await ScanEngine().duplicates(in: box.home.appendingPathComponent("in")).groups.isEmpty)
    }

    /// Without the way up: the window of VS Code can be ticked, and closing it ends the shells its helper started.
    @Test func aTerminalIsFoundThroughItsHelper() {
        let all = [
            (1, 0, "explorer.exe"), (10, 1, "code.exe"), (11, 10, "code.exe"), (12, 11, "conhost.exe"), (20, 1, "conemu64.exe"), (21, 20, "conemuc64.exe"),
            (30, 1, "notepad.exe"), (40, 1, "cmd.exe"), (41, 40, "conhost.exe"), (50, 99, "bash.exe"),
        ].map { RunningProcess(id: $0.0, parent: $0.1, name: $0.2) }
        #expect(OpenWindows.terminals(in: all) == [10, 11, 20, 40])
    }

    /// Without the order: the copy goes while the other file is there, and then that one goes too, because the same batch asks
    /// for it. Without the look at the Recycle Bin: what lies in it counts as the copy that stays.
    @Test func theLastCopyStaysWhateverTheBatchSays() async throws {
        let box = try Sandbox(), one = try box.file("one.bin"), two = try box.file("two.bin")
        func item(_ url: URL, copyOf copy: URL) -> TrashItem { TrashItem(url: url, expectedIdentity: FileIdentity(url: url), requiresCopy: copy) }
        let report = await box.trash.moveToTrash([item(one, copyOf: two), TrashItem(url: two, expectedIdentity: nil)])
        #expect(report.outcomes.map(\.isMoved) == [false, true] && one.exists && !two.exists)
        guard case .trashed(_, let trashed) = report.outcomes[1] else { return }
        #expect(await box.trash.moveToTrash([item(one, copyOf: trashed)]).outcomes.first?.isMoved == false)
        #expect(one.exists)
        #expect(await box.trash.undo(batch: report.batch).count == 1)
    }

    /// NTFS lets one file have two names, and the scan can't tell: removing one of them frees nothing.
    @Test func aSecondNameIsNoCopy() async throws {
        let box = try Sandbox(), one = try box.file("in/one.bin", size: 1_500_000)
        try box.file("in/two.bin", size: 1_500_000)
        // Foundation's `linkItem` makes a symbolic link here.
        let isLinked = box.home.appendingPathComponent("elsewhere.bin").path.windowsPath.withCString(encodedAs: UTF16.self) { new in
            one.path.windowsPath.withCString(encodedAs: UTF16.self) { CreateHardLinkW(new, $0, nil) }
        }
        #expect(isLinked)
        #expect(try await ScanEngine().duplicates(in: box.home.appendingPathComponent("in")).groups.isEmpty)
    }
}

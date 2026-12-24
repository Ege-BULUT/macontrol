import Foundation
import Testing
import WinSDK

/// `mctl.exe tui` in a real console, the one Windows Terminal gives its programs.
@Suite struct ConsoleTests {
    @Test func theInterfaceStartsAnswersAndLeaves() throws {
        let program = Bundle.main.bundleURL.appendingPathComponent("mctl.exe")
        let candidates = [program, URL(fileURLWithPath: ".build/debug/mctl.exe")]
        let path = try #require(candidates.first { FileManager.default.fileExists(atPath: $0.path) }?.path)
        let console = try Console(command: "\"\(path)\" tui", columns: 120, rows: 36)
        #expect(console.wait(for: "Overview", seconds: 20), "\(console.text.suffix(2_000))")
        console.type("5")
        #expect(console.wait(for: "Agent", seconds: 5))
        // The wheel and a click, as Windows Terminal sends them.
        console.type("\u{1B}[<35;10;10M\u{1B}[<0;10;10M\u{1B}[<0;10;10m")
        console.type("?")
        #expect(console.wait(for: "Quit", seconds: 5))
        console.type("q")
        console.type("q")
        #expect(console.exitCode(seconds: 10) == 0)
        #expect(console.text.contains("\u{1B}[?1049l") || console.text.contains("\u{1B}[?25h"))
        if let folder = ProcessInfo.processInfo.environment["CONSOLE_OUT"] {
            try Data(console.text.utf8).write(to: URL(fileURLWithPath: folder + "/tui.txt"))
        }
    }
}

private final class Console: @unchecked Sendable {
    // @unchecked: `bytes` is only touched under `lock`; the handles never change.
    private let lock = NSLock()
    private var bytes: [UInt8] = []
    private var input: HANDLE?, output: HANDLE?, console: HPCON?
    private var process = PROCESS_INFORMATION()

    init(command: String, columns: Int16, rows: Int16) throws {
        var childInput: HANDLE?, childOutput: HANDLE?
        guard CreatePipe(&childInput, &input, nil, 0), CreatePipe(&output, &childOutput, nil, 0) else { throw CocoaError(.fileReadUnknown) }
        guard CreatePseudoConsole(COORD(X: columns, Y: rows), childInput, childOutput, 0, &console) == 0 else { throw CocoaError(.fileReadUnknown) }
        CloseHandle(childInput)
        CloseHandle(childOutput)
        var size: SIZE_T = 0
        InitializeProcThreadAttributeList(nil, 1, 0, &size)
        let list = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: 16)
        defer { list.deallocate() }
        var startup = STARTUPINFOEXW()
        startup.StartupInfo.cb = DWORD(MemoryLayout<STARTUPINFOEXW>.size)
        // STARTF_USESTDHANDLES with none given: else the child writes to the pipe this test run itself writes to.
        startup.StartupInfo.dwFlags = 0x100
        startup.lpAttributeList = OpaquePointer(list)
        InitializeProcThreadAttributeList(startup.lpAttributeList, 1, 0, &size)
        // PROC_THREAD_ATTRIBUTE_PSEUDOCONSOLE
        UpdateProcThreadAttribute(startup.lpAttributeList, 0, 0x20016, console, SIZE_T(MemoryLayout<HPCON>.size), nil, nil)
        var line = Array(command.utf16) + [0]
        // EXTENDED_STARTUPINFO_PRESENT
        let started = withUnsafeMutablePointer(to: &startup) { startup in
            startup.withMemoryRebound(to: STARTUPINFOW.self, capacity: 1) { CreateProcessW(nil, &line, nil, nil, false, 0x80000, nil, nil, $0, &process) }
        }
        guard started else { throw CocoaError(.executableLoad) }
        Thread.detachNewThread { [self] in
            var buffer = [UInt8](repeating: 0, count: 1 << 16), count: DWORD = 0
            while ReadFile(output, &buffer, DWORD(buffer.count), &count, nil), count > 0 {
                lock.withLock { bytes += buffer[..<Int(count)] }
            }
        }
    }

    var text: String { lock.withLock { String(decoding: bytes, as: UTF8.self) } }

    func type(_ keys: String) {
        var count: DWORD = 0
        let bytes = Array(keys.utf8)
        WriteFile(input, bytes, DWORD(bytes.count), &count, nil)
        Sleep(400)
    }

    func wait(for words: String, seconds: Int) -> Bool {
        for _ in 0..<(seconds * 10) {
            if text.contains(words) { return true }
            Sleep(100)
        }
        return false
    }

    func exitCode(seconds: Int) -> UInt32? {
        guard WaitForSingleObject(process.hProcess, DWORD(seconds * 1000)) == 0 else {
            TerminateProcess(process.hProcess, 9)
            return nil
        }
        var code: DWORD = 0
        GetExitCodeProcess(process.hProcess, &code)
        Sleep(300)
        ClosePseudoConsole(console)
        return code
    }
}

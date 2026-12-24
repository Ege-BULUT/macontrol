import Foundation
import MacontrolCore
import WinSDK

extension MemoryReading {
    public static func current() -> MemoryReading? {
        var status = MEMORYSTATUSEX()
        status.dwLength = DWORD(MemoryLayout<MEMORYSTATUSEX>.size)
        guard GlobalMemoryStatusEx(&status) else { return nil }
        let used = status.ullTotalPhys - status.ullAvailPhys
        let left = Double(status.ullAvailPhys) / Double(max(status.ullTotalPhys, 1))
        return MemoryReading(
            total: status.ullTotalPhys, programs: used, system: 0, compressed: 0, swap: inPageFiles(),
            pressure: left < 0.05 ? .critical : left < 0.12 ? .tight : .normal
        )
    }

    /// Windows says it in pages, which are 4 KB on x64 and on ARM.
    private static func inPageFiles() -> UInt64 {
        var pages: UInt64 = 0
        _ = K32EnumPageFilesW({ sum, file, _ in
            if let sum, let file { sum.assumingMemoryBound(to: UInt64.self).pointee += UInt64(file.pointee.TotalInUse) }
            return true
        }, &pages)
        return pages * 4096
    }
}

extension ProgramMemory {
    /// Every program this user may ask about, largest first.
    public static func current() -> [ProgramMemory] {
        grouped(RunningProcess.all().compactMap { process in
            // Query, and nothing else.
            guard let handle = OpenProcess(0x1000, false, process.id) else { return nil }
            defer { CloseHandle(handle) }
            guard let path = RunningProcess.path(of: handle), let bytes = privateBytes(handle) else { return nil }
            return (Int32(bitPattern: process.id), path, bytes)
        })
    }

    /// What only this process holds, wherever it is kept.
    private static func privateBytes(_ process: HANDLE) -> UInt64? {
        var counters = PROCESS_MEMORY_COUNTERS_EX()
        let size = DWORD(MemoryLayout<PROCESS_MEMORY_COUNTERS_EX>.size)
        counters.cb = size
        // Declared for the older struct, which this one begins with.
        let isRead = withUnsafeMutablePointer(to: &counters) {
            $0.withMemoryRebound(to: PROCESS_MEMORY_COUNTERS.self, capacity: 1) { K32GetProcessMemoryInfo(process, $0, size) }
        }
        return isRead ? UInt64(counters.PrivateUsage) : nil
    }
}

/// One running program, by its number.
struct RunningProcess {
    let id: DWORD
    let parent: DWORD

    static func all() -> [RunningProcess] {
        guard let list = CreateToolhelp32Snapshot(0x2, 0), list != INVALID_HANDLE_VALUE else { return [] }
        defer { CloseHandle(list) }
        var entry = PROCESSENTRY32W(), found: [RunningProcess] = []
        entry.dwSize = DWORD(MemoryLayout<PROCESSENTRY32W>.size)
        var more = Process32FirstW(list, &entry)
        while more {
            found.append(RunningProcess(id: entry.th32ProcessID, parent: entry.th32ParentProcessID))
            more = Process32NextW(list, &entry)
        }
        return found
    }

    /// `C:/Program Files/x/x.exe`.
    static func path(of process: HANDLE) -> String? {
        var buffer = [UInt16](repeating: 0, count: 32_768), length = DWORD(buffer.count)
        guard QueryFullProcessImageNameW(process, 0, &buffer, &length), length > 0 else { return nil }
        return String(decoding: buffer.prefix(Int(length)), as: UTF16.self).replacingOccurrences(of: "\\", with: "/")
    }
}

/// Programs with a window, and asking one to close, as its own close button does.
public enum OpenWindows {
    /// Not Windows' own, whose windows are the desktop and the taskbar, and not the terminal macontrol runs in.
    public static func closable() -> Set<Int32> {
        let processes = Dictionary(RunningProcess.all().map { ($0.id, $0.parent) }, uniquingKeysWith: { first, _ in first })
        var own: Set<DWORD> = [], next = GetCurrentProcessId()
        while next > 4, own.insert(next).inserted, let parent = processes[next] { next = parent }
        // Windows Terminal is not always the parent: the console's window belongs to it.
        if let console = GetConsoleWindow(), let terminal = GetAncestor(console, 3) { own.insert(process(of: terminal)) }
        let windows = (Here.environment("SystemRoot") ?? #"C:\Windows"#).replacingOccurrences(of: "\\", with: "/").lowercased() + "/"
        return Set(all().map(process).filter { id in
            guard id > 4, !own.contains(id), let handle = OpenProcess(0x1000, false, id) else { return false }
            defer { CloseHandle(handle) }
            guard let path = RunningProcess.path(of: handle) else { return false }
            return !path.lowercased().hasPrefix(windows)
        }.map { Int32(bitPattern: $0) })
    }

    /// Posts WM_CLOSE to its windows. A program with unsaved work asks first, and may stay open. A window that waits for
    /// its own dialog is disabled, and nobody could click its close button either.
    public static func close(_ id: Int32) {
        for window in all() where process(of: window) == DWORD(bitPattern: id) && IsWindowEnabled(window) { PostMessageW(window, 0x10, 0, 0) }
    }

    public static func isRunning(_ id: Int32) -> Bool {
        // To wait for its end, for no time at all.
        guard let handle = OpenProcess(0x10_0000, false, DWORD(bitPattern: id)) else {
            // It is there, and may not be asked.
            return WindowsError().isDenied
        }
        defer { CloseHandle(handle) }
        return WaitForSingleObject(handle, 0) == 0x102
    }

    private static func process(of window: HWND) -> DWORD {
        var id: DWORD = 0
        GetWindowThreadProcessId(window, &id)
        return id
    }

    /// Closing a terminal ends whatever runs in it, without a question. The last one is what a Store app shows, which is
    /// asleep in the background and does not answer.
    private static let leftAlone: Set = ["ConsoleWindowClass", "CASCADIA_HOSTING_WINDOW_CLASS", "Windows.UI.Core.CoreWindow"]

    private static func kind(of window: HWND) -> String {
        var name = [UInt16](repeating: 0, count: 256)
        let length = GetClassNameW(window, &name, Int32(name.count))
        return String(decoding: name.prefix(Int(max(0, length))), as: UTF16.self)
    }

    /// Windows a user sees and can close: visible, with a title, not a dialog of another one, and not a terminal.
    private static func all() -> [HWND] {
        var found: [HWND] = []
        withUnsafeMutablePointer(to: &found) { list in
            _ = EnumWindows({ window, parameter in
                guard let window, IsWindowVisible(window), GetWindow(window, 4) == nil, GetWindowTextLengthW(window) > 0 else { return true }
                UnsafeMutablePointer<[HWND]>(bitPattern: Int(parameter))?.pointee.append(window)
                return true
            }, LPARAM(Int(bitPattern: list)))
        }
        return found.filter { !leftAlone.contains(kind(of: $0)) }
    }
}

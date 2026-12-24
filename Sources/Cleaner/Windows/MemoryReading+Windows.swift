import Foundation
import MacontrolCore
import WinSDK

extension MemoryReading {
    public static func current() -> MemoryReading? {
        var status = MEMORYSTATUSEX()
        status.dwLength = DWORD(MemoryLayout<MEMORYSTATUSEX>.size)
        guard GlobalMemoryStatusEx(&status) else { return nil }
        let used = status.ullTotalPhys - status.ullAvailPhys
        // Windows keeps room for what programs asked for in memory and the page file together. What is beyond the memory
        // itself has to be on the disk.
        let promised = status.ullTotalPageFile - status.ullAvailPageFile
        let left = Double(status.ullAvailPhys) / Double(max(status.ullTotalPhys, 1))
        return MemoryReading(
            total: status.ullTotalPhys, programs: used, system: 0, compressed: 0, swap: promised > status.ullTotalPhys ? promised - status.ullTotalPhys : 0,
            pressure: left < 0.05 ? .critical : left < 0.12 ? .tight : .normal
        )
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

    private typealias Counters = @convention(c) (HANDLE?, UnsafeMutableRawPointer?, DWORD) -> Int32

    /// What only this process holds, wherever it is kept.
    private static func privateBytes(_ process: HANDLE) -> UInt64? {
        // psapi.h is not part of the WinSDK module; the call is in kernel32 all the same.
        let kernel = "kernel32.dll".withCString(encodedAs: UTF16.self) { GetModuleHandleW($0) }
        guard let call = GetProcAddress(kernel, "K32GetProcessMemoryInfo") else { return nil }
        // PROCESS_MEMORY_COUNTERS_EX: two 32-bit numbers, then nine sizes, PrivateUsage last.
        var counters = [UInt64](repeating: 0, count: 10)
        let size = DWORD(counters.count * 8)
        counters[0] = UInt64(size)
        return unsafeBitCast(call, to: Counters.self)(process, &counters, size) != 0 ? counters[9] : nil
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
        let windows = (ProcessInfo.processInfo.environment["SystemRoot"] ?? #"C:\Windows"#).replacingOccurrences(of: "\\", with: "/").lowercased() + "/"
        return Set(all().map(process).filter { id in
            guard id > 4, !own.contains(id), let handle = OpenProcess(0x1000, false, id) else { return false }
            defer { CloseHandle(handle) }
            guard let path = RunningProcess.path(of: handle) else { return false }
            return !path.lowercased().hasPrefix(windows)
        }.map { Int32(bitPattern: $0) })
    }

    /// Posts WM_CLOSE to its windows. A program with unsaved work asks first, and may stay open.
    public static func close(_ id: Int32) {
        for window in all() where process(of: window) == DWORD(bitPattern: id) { PostMessageW(window, 0x10, 0, 0) }
    }

    public static func isRunning(_ id: Int32) -> Bool {
        // To wait for its end, for no time at all.
        guard let handle = OpenProcess(0x10_0000, false, DWORD(bitPattern: id)) else { return false }
        defer { CloseHandle(handle) }
        return WaitForSingleObject(handle, 0) == 0x102
    }

    private static func process(of window: HWND) -> DWORD {
        var id: DWORD = 0
        GetWindowThreadProcessId(window, &id)
        return id
    }

    /// Windows a user sees and can close: visible, with a title, and not a dialog of another one.
    private static func all() -> [HWND] {
        var found: [HWND] = []
        withUnsafeMutablePointer(to: &found) { list in
            _ = EnumWindows({ window, parameter in
                guard let window, IsWindowVisible(window), GetWindow(window, 4) == nil, GetWindowTextLengthW(window) > 0 else { return true }
                UnsafeMutablePointer<[HWND]>(bitPattern: Int(parameter))?.pointee.append(window)
                return true
            }, LPARAM(Int(bitPattern: list)))
        }
        return found
    }
}

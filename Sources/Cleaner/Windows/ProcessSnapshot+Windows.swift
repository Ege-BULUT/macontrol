import Foundation
import WinSDK

extension ProcessSnapshot {
    /// The programs running now, by the name of their file without `.exe`.
    ///
    /// Which files they hold open is not listed: Windows itself refuses to move a folder while anything in it is open,
    /// so a cache in use stays where it is and the clean says so.
    public static func current(under root: URL) -> ProcessSnapshot {
        guard let list = CreateToolhelp32Snapshot(0x2, 0), list != INVALID_HANDLE_VALUE else {
            return ProcessSnapshot(apps: [], openFiles: [], uninspected: ["the running programs"])
        }
        defer { CloseHandle(list) }
        var entry = PROCESSENTRY32W(), names = Set<String>()
        entry.dwSize = DWORD(MemoryLayout<PROCESSENTRY32W>.size)
        var found = Process32FirstW(list, &entry)
        while found {
            let file = withUnsafeBytes(of: entry.szExeFile) { String(decoding: $0.bindMemory(to: UInt16.self).prefix { $0 != 0 }, as: UTF16.self) }
            names.insert(file.lowercased().hasSuffix(".exe") ? String(file.dropLast(4)) : file)
            found = Process32NextW(list, &entry)
        }
        return ProcessSnapshot(apps: names.sorted().map { RunningApp(bundleIdentifier: nil, bundleName: nil, executableName: $0) }, openFiles: [])
    }
}

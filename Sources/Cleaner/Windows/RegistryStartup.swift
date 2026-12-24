import Foundation
import MacontrolCore
import WinSDK

/// What Windows starts when this user signs in: the Run keys and the two Startup folders. Off and on go through Windows'
/// own `StartupApproved` flag, the one Task Manager writes, so the entry itself is never changed.
///
/// Scheduled tasks, services and Store apps are left to Windows' own tools.
public struct RegistryStartup: Sendable {
    private struct Source {
        let id: String
        let isMachine: Bool
        /// Below `software`; nil for a Startup folder.
        let run: String?
        let folder: URL?
        /// Below `software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\StartupApproved`.
        let approved: String
        /// All users' entries have their flag in the machine's part of the registry.
        var control: StartupItem.Control { isMachine ? .administrator : .user }
        var when: String { isMachine ? "At sign-in, for everyone" : "At sign-in, for you" }
    }

    private let software: String
    private let sources: [Source]

    /// `software` and the folders are Windows' own, except in tests.
    public init(software: String = "Software", userFolder: URL? = RegistryStartup.startupFolder(in: "APPDATA"), everyonesFolder: URL? = RegistryStartup.startupFolder(in: "ProgramData")) {
        self.software = software
        let run = #"Microsoft\Windows\CurrentVersion\Run"#
        sources = [
            Source(id: "user/run", isMachine: false, run: run, folder: nil, approved: "Run"),
            Source(id: "user/folder", isMachine: false, run: nil, folder: userFolder, approved: "StartupFolder"),
            Source(id: "everyone/run", isMachine: true, run: run, folder: nil, approved: "Run"),
            Source(id: "everyone/run32", isMachine: true, run: #"WOW6432Node\"# + run, folder: nil, approved: "Run32"),
            Source(id: "everyone/folder", isMachine: true, run: nil, folder: everyonesFolder, approved: "StartupFolder"),
        ]
    }

    public static func startupFolder(in variable: String) -> URL? {
        Here.environment(variable).map {
            URL(fileURLWithPath: $0.replacingOccurrences(of: "\\", with: "/") + "/Microsoft/Windows/Start Menu/Programs/Startup")
        }
    }

    public var asSwitch: StartupSwitch { StartupSwitch(items: { items() }, set: { try set($0, $1) }) }

    public func items() -> [StartupItem] {
        sources.flatMap { source in
            entries(of: source).map { name, command, file in
                let program = command.map { Self.program(of: Self.expanded($0)) }
                // "rundll32.exe x.dll" is found by Windows on its own path; only a full path can be checked.
                let isMissing = program.map { $0.dropFirst().hasPrefix(":") && Self.isGone($0) && Self.isGone($0 + ".exe") } ?? false
                return StartupItem(
                    id: "\(source.id)/\(name)", name: file?.deletingPathExtension().lastPathComponent ?? name, label: name, program: program ?? file?.path,
                    when: source.when, isOn: isApproved(name, in: source), isMissing: isMissing, control: source.control, file: file
                )
            }
        }
    }

    public func set(_ item: StartupItem, _ isOn: Bool) throws {
        guard item.control == .user, let source = sources.first(where: { "\($0.id)/\(item.label)" == item.id }), !source.isMachine else {
            throw StartupProblem("An administrator can switch this in Task Manager.")
        }
        guard entries(of: source).contains(where: { $0.name == item.label }) else { throw StartupProblem("It is no longer there.") }
        // As Task Manager writes it: 2 is on, 3 is off, then when it was switched off.
        var flag = [UInt8](repeating: 0, count: 12)
        flag[0] = isOn ? 2 : 3
        if !isOn { withUnsafeBytes(of: Date().windowsTicks.littleEndian) { flag.replaceSubrange(4..<12, with: $0) } }
        var key: HKEY?
        var status = RegCreateKeyExW(HKEY_CURRENT_USER, wide(approvedKey(source)), 0, nil, 0, Self.setValue, nil, &key, nil)
        guard status == 0, let key else { throw WindowsError(code: UInt32(bitPattern: status)) }
        defer { RegCloseKey(key) }
        status = RegSetValueExW(key, wide(item.label), 0, Self.binary, flag, DWORD(flag.count))
        guard status == 0 else { throw WindowsError(code: UInt32(bitPattern: status)) }
    }

    // MARK: Reading

    // winreg.h builds these from casts, which Swift does not import.
    private static let read: DWORD = 0x2_0019, setValue: DWORD = 0x2
    private static let text: DWORD = 1, expandableText: DWORD = 2, binary: DWORD = 3

    private func approvedKey(_ source: Source) -> String { software + #"\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\"# + source.approved }

    private func entries(of source: Source) -> [(name: String, command: String?, file: URL?)] {
        if let folder = source.folder {
            let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            return files.filter { $0.lastPathComponent.lowercased() != "desktop.ini" }.map { ($0.lastPathComponent, nil, $0) }
        }
        guard let run = source.run else { return [] }
        return values(of: source.isMachine ? HKEY_LOCAL_MACHINE : HKEY_CURRENT_USER, software + "\\" + run).compactMap { name, type, bytes in
            guard !name.isEmpty, type == Self.text || type == Self.expandableText else { return nil }
            let units = stride(from: 0, to: bytes.count - 1, by: 2).map { UInt16(bytes[$0]) | UInt16(bytes[$0 + 1]) << 8 }
            return (name, String(decoding: units.prefix { $0 != 0 }, as: UTF16.self), nil)
        }
    }

    /// No flag means that nobody ever switched it off. The lowest bit says off.
    private func isApproved(_ name: String, in source: Source) -> Bool {
        let flags = values(of: source.isMachine ? HKEY_LOCAL_MACHINE : HKEY_CURRENT_USER, approvedKey(source))
        guard let flag = flags.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }), let first = flag.bytes.first else { return true }
        return first & 1 == 0
    }

    private func values(of root: HKEY, _ path: String) -> [(name: String, type: DWORD, bytes: [UInt8])] {
        var key: HKEY?
        guard RegOpenKeyExW(root, wide(path), 0, Self.read, &key) == 0, let key else { return [] }
        defer { RegCloseKey(key) }
        var found: [(name: String, type: DWORD, bytes: [UInt8])] = []
        // The longest name Windows allows, and far more than a command line can be.
        var name = [UInt16](repeating: 0, count: 16_384), bytes = [UInt8](repeating: 0, count: 65_536)
        for index in 0..<DWORD(10_000) {
            var nameLength = DWORD(name.count), size = DWORD(bytes.count), type: DWORD = 0
            let status = RegEnumValueW(key, index, &name, &nameLength, nil, &type, &bytes, &size)
            // 234: one value is larger than that, so it is no command. The next one may be.
            if status == 234 { continue }
            guard status == 0 else { break }
            found.append((String(decoding: name.prefix(Int(nameLength)), as: UTF16.self), type, Array(bytes.prefix(Int(size)))))
        }
        return found
    }

    /// Not merely out of reach: a closed folder or a drive that is not there now says nothing about the program. Asked as
    /// Windows itself reads the entry, so without `windowsPath`, which takes a doubled "\" or a ".." literally.
    private static func isGone(_ program: String) -> Bool {
        // INVALID_FILE_ATTRIBUTES.
        func isMissing(_ path: String) -> Bool { GetFileAttributesW(wide(path)) == 0xFFFF_FFFF && WindowsError().isMissing }
        let path = program.replacingOccurrences(of: "/", with: "\\")
        return isMissing(path) && !isMissing(String(path.prefix(2)) + "\\")
    }

    /// `%ProgramFiles%\x` with the folder filled in.
    private static func expanded(_ command: String) -> String {
        var buffer = [UInt16](repeating: 0, count: 32_768)
        let length = ExpandEnvironmentStringsW(wide(command), &buffer, DWORD(buffer.count))
        return length > 0 && Int(length) <= buffer.count ? String(decoding: buffer.prefix { $0 != 0 }, as: UTF16.self) : command
    }

    /// The program in a command line. Without quotes Windows tries every space as the end, shortest first.
    static func program(of command: String, exists: (String) -> Bool = { (try? WindowsFile($0))?.isFolder == false }) -> String {
        let command = command.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "\\", with: "/")
        if command.hasPrefix("\"") { return String(command.dropFirst().prefix { $0 != "\"" }) }
        let spaces = command.indices.filter { command[$0] == " " } + [command.endIndex]
        for end in spaces {
            let path = String(command[..<end])
            for candidate in [path, path + ".exe"] where exists(candidate) { return candidate }
        }
        // It is gone: up to its ending, or the first word.
        return String(command[..<(command.range(of: ".exe", options: .caseInsensitive)?.upperBound ?? spaces[0])])
    }
}

/// Text as Windows' calls take it.
private func wide(_ text: String) -> [UInt16] { Array(text.utf16) + [0] }

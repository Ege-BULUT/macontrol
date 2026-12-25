import Foundation

/// What this system calls things, in the sentences people read, and where macontrol keeps its own files on it.
public enum Here {
    /// A path as a person types it, with "~" for home.
    public static func url(typed path: String) -> URL {
        #if os(Windows)
        let isInHome = path == "~" || path.hasPrefix("~/") || path.hasPrefix("~\\")
        return URL(fileURLWithPath: isInHome ? FileManager.default.homeDirectoryForCurrentUser.path + path.dropFirst() : path).standardized
        #else
        return URL(fileURLWithPath: (path as NSString).expandingTildeInPath).standardized
        #endif
    }

    #if os(Windows)
    public static let trash = "Recycle Bin"
    public static let fileManager = "File Explorer"
    public static let system = "Windows"
    public static let computer = "PC"
    public static let cloud = "a cloud folder"
    public static let cloudDrive = "the cloud folder"

    /// One of this process's environment variables. Windows ignores their case, Foundation's dictionary does not.
    public static func environment(_ name: String) -> String? {
        ProcessInfo.processInfo.environment.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value
    }

    /// The undo journal, plans, rules and folder totals.
    public static var folder: URL {
        let local = environment("LOCALAPPDATA").map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("AppData/Local")
        return local.appendingPathComponent("Macontrol")
    }

    /// `C:/` as a rule.
    public static var startupDisk: URL { URL(fileURLWithPath: (environment("SystemDrive") ?? "C:") + "/") }
    public static var root: URL { startupDisk }
    #else
    public static let trash = "Trash"
    public static let fileManager = "Finder"
    public static let system = "macOS"
    public static let computer = "Mac"
    public static let cloud = "iCloud"
    public static let cloudDrive = "iCloud Drive"

    /// The undo journal, plans, rules and folder totals.
    public static var folder: URL { URL.applicationSupportDirectory.appendingPathComponent("Macontrol") }

    /// The Data volume holds everything writable; walking "/" would count it twice through firmlinks (F-0031).
    public static var startupDisk: URL { URL(fileURLWithPath: "/System/Volumes/Data") }
    /// The same disk under the name and with the free space the user knows.
    public static var root: URL { URL(fileURLWithPath: "/") }
    #endif

    /// The folder where macOS, Windows or Linux keeps what was thrown away, or a network disk does (Synology, QNAP, Samba).
    /// What lies in it goes for good at the next emptying.
    public static func isTrash(folder name: some StringProtocol) -> Bool {
        let name = name.lowercased()
        // ".Trash", ".Trashes", and ".Trash-1000" on a disk that was in a computer with Linux.
        return name.hasPrefix(".trash") || [".recycle", "#recycle", "@recycle", "$recycle.bin"].contains(name)
    }

    /// Whether `path` starts at the top of a disk: "/Users/me", and "C:/Users/me" on Windows.
    public static func isAbsolute(_ path: String) -> Bool {
        #if os(Windows)
        path.hasPrefix("//") || path.hasPrefix("\\\\") || path.wholeMatch(of: /[A-Za-z]:([\/\\].*)?/) != nil
        #else
        path.hasPrefix("/")
        #endif
    }
}

extension String {
    /// The last part of a path, and the rest, for paths that are kept as text.
    public var lastPathPart: String { split(separator: "/").last.map(String.init) ?? self }

    /// What follows a name's last dot, in small letters: "app". Empty without a dot.
    public var nameExtension: String { lastIndex(of: ".").map { self[index(after: $0)...].lowercased() } ?? "" }

    public var parentPath: String {
        guard let slash = lastIndex(of: "/") else { return "" }
        return slash == startIndex ? "/" : String(self[..<slash])
    }
}

extension URL {
    /// The folder it is in, the folder that one is in, and so on, without the top of the disk.
    public var enclosingFolders: [URL] {
        var folders: [URL] = [], folder = deletingLastPathComponent(), above = folder.deletingLastPathComponent()
        // Only the top's path ends in a slash: "/" and "C:/".
        while !folder.path.hasSuffix("/"), above.path.utf8.count < folder.path.utf8.count {
            folders.append(folder)
            (folder, above) = (above, above.deletingLastPathComponent())
        }
        return folders
    }
}

/// Reads or replaces one of macontrol's own files. On Windows both fail while a virus scanner or another macontrol has
/// the file open for a moment, so it tries again for a second. A missing file fails at once.
public func retryingWhileInUse<T>(_ work: () throws -> T) throws -> T {
    #if os(Windows)
    for _ in 0..<50 {
        do {
            return try work()
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            throw error
        } catch {
            Thread.sleep(forTimeInterval: 0.02)
        }
    }
    #endif
    return try work()
}

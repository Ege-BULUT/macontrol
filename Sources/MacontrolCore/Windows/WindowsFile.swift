import Foundation
import WinSDK

/// Why Windows refused something, by its error number.
public struct WindowsError: LocalizedError, Equatable {
    public let code: UInt32

    public init(code: UInt32 = GetLastError()) { self.code = code }

    /// The path, or a folder on the way to it, does not exist.
    public var isMissing: Bool { [2, 3, 15, 53, 67].contains(code) }
    /// Access denied, or a privilege is needed.
    public var isDenied: Bool { [5, 1314].contains(code) }
    /// Another program has it open in a way that does not allow this.
    public var isInUse: Bool { [32, 33].contains(code) }

    public var errorDescription: String? {
        switch true {
        case isMissing: "It is no longer there."
        case isDenied: "Windows denied access to it."
        case isInUse: "Another program has it open."
        default: "Windows error \(code)."
        }
    }
}

/// An open file or folder. What it is and what is done to it go through one handle, so a path swapped for something else
/// in between changes nothing.
///
/// Paths are spelled with "/" everywhere in macontrol, as `URL.path` does: `C:/Users/me/x`. Only the calls below turn
/// them into `\\?\C:\Users\me\x`, which also lifts the 260 character limit.
public final class WindowsFile {
    public static let readAttributes: UInt32 = 0x80
    /// Renaming or moving it. Listing a folder needs `list`.
    public static let delete: UInt32 = 0x1_0000
    public static let list: UInt32 = 0x1

    public let handle: HANDLE
    /// The volume's serial number and the file's index on it. NTFS keeps the index until the file is deleted.
    public let identity: FileIdentity
    public let attributes: UInt32
    public let linkCount: Int
    public let size: UInt64

    /// Opens what is at `path` itself, a link included, unless `followingLinks`. Nothing is locked: every kind of
    /// `sharing` stays allowed (read 1, write 2, delete 4), and files kept online only are not downloaded.
    public init(_ path: String, access: UInt32 = WindowsFile.readAttributes, sharing: UInt32 = 0x7, followingLinks: Bool = false) throws {
        // Folders need backup semantics; the other two are "the link itself" and "do not fetch from the cloud".
        let flags: UInt32 = 0x0200_0000 | 0x0010_0000 | (followingLinks ? 0 : 0x0020_0000)
        let opened = path.windowsPath.withCString(encodedAs: UTF16.self) { CreateFileW($0, access, sharing, nil, 3, flags, nil) }
        guard let opened, opened != INVALID_HANDLE_VALUE else { throw WindowsError() }
        var information = BY_HANDLE_FILE_INFORMATION()
        guard GetFileInformationByHandle(opened, &information) else {
            let error = WindowsError()
            CloseHandle(opened)
            throw error
        }
        handle = opened
        identity = FileIdentity(
            device: Int32(bitPattern: information.dwVolumeSerialNumber),
            inode: UInt64(information.nFileIndexHigh) << 32 | UInt64(information.nFileIndexLow)
        )
        attributes = information.dwFileAttributes
        linkCount = Int(information.nNumberOfLinks)
        size = UInt64(information.nFileSizeHigh) << 32 | UInt64(information.nFileSizeLow)
    }

    deinit { CloseHandle(handle) }

    public var isFolder: Bool { attributes & 0x10 != 0 }
    public var isLink: Bool { attributes & 0x400 != 0 }

    /// The one path this object really has: links and short names resolved, in the case it is stored in.
    public func path() throws -> String {
        var buffer = [UInt16](repeating: 0, count: 32_768)
        let length = GetFinalPathNameByHandleW(handle, &buffer, UInt32(buffer.count), 0)
        guard length > 0, Int(length) < buffer.count else { throw WindowsError() }
        var path = String(decoding: buffer.prefix(Int(length)), as: UTF16.self)
        if path.hasPrefix(#"\\?\UNC\"#) { path = #"\\"# + path.dropFirst(8) } else if path.hasPrefix(#"\\?\"#) { path = String(path.dropFirst(4)) }
        return path.replacingOccurrences(of: "\\", with: "/")
    }

    /// On-disk bytes, and the newest of its times: written, changed, or put there.
    public func details() throws -> (allocated: UInt64, newest: Date) {
        // FILE_STANDARD_INFO starts with the allocation size; FILE_BASIC_INFO is four times: created, read, written, changed.
        var standard = [Int64](repeating: 0, count: 3), basic = [Int64](repeating: 0, count: 5)
        guard GetFileInformationByHandleEx(handle, FileStandardInfo, &standard, 24), GetFileInformationByHandleEx(handle, FileBasicInfo, &basic, 40) else {
            throw WindowsError()
        }
        return (UInt64(max(0, standard[0])), Date(windowsTicks: max(basic[0], basic[2], basic[3])))
    }

    /// The names of its streams: `::$DATA` is the file as everyone knows it. Nil when Windows did not say. Asked through this
    /// handle, because opening the file again could fail on how it is open now.
    public func streams() -> [String]? {
        var buffer = [UInt64](repeating: 0, count: 8192)
        guard GetFileInformationByHandleEx(handle, FileStreamInfo, &buffer, UInt32(buffer.count * 8)) else {
            // Nothing to list, and a disk that knows no streams.
            return [38, 87].contains(GetLastError()) ? [] : nil
        }
        return buffer.withUnsafeBytes { bytes in
            var names: [String] = [], start = 0
            while true {
                // FILE_STREAM_INFO: how far the next one is, the length of the name in bytes, two sizes, the name.
                let next = Int(bytes.load(fromByteOffset: start, as: UInt32.self)), length = Int(bytes.load(fromByteOffset: start + 4, as: UInt32.self))
                guard start + 24 + length <= bytes.count else { return nil }
                names.append(UnsafeRawBufferPointer(rebasing: bytes[(start + 24)..<(start + 24 + length)]).withMemoryRebound(to: UInt16.self) {
                    String(decoding: $0, as: UTF16.self)
                })
                guard next > 0 else { return names }
                start += next
            }
        }
    }
}

extension Date {
    /// 100-nanosecond steps since 1601.
    public init(windowsTicks: Int64) { self.init(timeIntervalSince1970: Double(windowsTicks - 116_444_736_000_000_000) / 10_000_000) }
    public var windowsTicks: Int64 { Int64(timeIntervalSince1970 * 10_000_000) + 116_444_736_000_000_000 }
}

extension String {
    /// `C:/Users/me/x` as Windows' file calls take it, at any length.
    public var windowsPath: String {
        let path = replacingOccurrences(of: "/", with: "\\")
        if path.hasPrefix(#"\\?\"#) { return path }
        if path.hasPrefix(#"\\"#) { return #"\\?\UNC\"# + path.dropFirst(2) }
        return path.dropFirst().hasPrefix(":") ? #"\\?\"# + (path.count == 2 ? path + "\\" : path) : path
    }
}

/// Held until it goes: no other process has `file` meanwhile. Waits its turn for ten seconds.
public final class FileLock {
    private let handle: HANDLE

    public init(_ file: URL) throws {
        for _ in 0..<1000 {
            // Read and write, shared with nobody, made if missing.
            let opened = file.path.windowsPath.withCString(encodedAs: UTF16.self) { CreateFileW($0, 0xC000_0000, 0, nil, 4, 0x80, nil) }
            if let opened, opened != INVALID_HANDLE_VALUE {
                handle = opened
                return
            }
            let error = WindowsError()
            guard error.isInUse else { throw error }
            Sleep(10)
        }
        throw WindowsError(code: 32)
    }

    deinit { CloseHandle(handle) }
}

/// Runs `work` while no other process holds `file`, waiting for its turn.
public func withFileLock<T>(_ file: URL, _ work: () throws -> T) throws -> T {
    let lock = try FileLock(file)
    return try withExtendedLifetime(lock, work)
}

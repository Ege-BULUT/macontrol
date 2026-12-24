#if os(macOS)
import Darwin
#else
import WinSDK
#endif
import Foundation

/// The bytes of one regular file, read in fixed steps. Never through a link at `url`, and never a file that is only in
/// the cloud, because reading it would download it.
public final class FileBytes {
    public let identity: FileIdentity
    public let size: UInt64
    #if os(Windows)
    private let file: WindowsFile
    private let changed: Date
    #else
    private let descriptor: Int32
    private let changed: timespec
    #endif

    /// `isSteady`: on Windows, nobody may write to it while it is open, and it does not open while someone does. Windows
    /// may note a change only when the writer is done, so the time of the last one proves less there.
    public init?(_ url: URL, isSteady: Bool = false) {
        #if os(Windows)
        // FILE_READ_DATA. A cloud placeholder is a link, or says that its data is offline or recalled on reading.
        guard let file = try? WindowsFile(url.path, access: WindowsFile.readAttributes | 0x1, sharing: isSteady ? 0x5 : 0x7),
              !file.isFolder, !file.isLink, file.attributes & 0x40_1000 == 0, let times = try? file.details() else { return nil }
        self.file = file
        changed = times.newest
        (identity, size) = (file.identity, file.size)
        #else
        // O_NONBLOCK: a pipe with this name must not hold the caller.
        let opened = open(url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard opened >= 0 else { return nil }
        var info = stat()
        guard fstat(opened, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_flags & UInt32(SF_DATALESS) == 0 else {
            close(opened)
            return nil
        }
        descriptor = opened
        identity = FileIdentity(device: info.st_dev, inode: info.st_ino)
        size = UInt64(info.st_size)
        changed = info.st_ctimespec
        #endif
    }

    // ponytail: FAT notes changes in steps of two seconds, so a write right after another one goes unseen on a USB stick.
    // Refusing files that changed in the last three seconds would close it.
    /// Whether this very file is still at `url`, and nothing was written to it since it was opened. An open file can be
    /// read to its end after someone deleted it.
    public func isStill(at url: URL) -> Bool {
        #if os(Windows)
        guard let now = try? WindowsFile(url.path) else { return false }
        return now.identity == identity && (try? now.details())?.newest == changed
        #else
        var now = stat()
        return lstat(url.path, &now) == 0 && FileIdentity(device: now.st_dev, inode: now.st_ino) == identity
            && now.st_ctimespec.tv_sec == changed.tv_sec && now.st_ctimespec.tv_nsec == changed.tv_nsec
        #endif
    }

    /// More bytes than `read` gives: a resource fork, or on Windows any stream beside the first but the mark on downloads.
    var hasSecondPart: Bool {
        #if os(Windows)
        guard let path = try? file.path() else { return true }
        var stream = WIN32_FIND_STREAM_DATA()
        let search = path.windowsPath.withCString(encodedAs: UTF16.self) { FindFirstStreamW($0, FindStreamInfoStandard, &stream, 0) }
        // Disks without streams say so with an error.
        guard let search, search != INVALID_HANDLE_VALUE else { return false }
        defer { FindClose(search) }
        repeat {
            let name = withUnsafeBytes(of: stream.cStreamName) { String(decoding: $0.bindMemory(to: UInt16.self).prefix { $0 != 0 }, as: UTF16.self) }
            if !["::$data", ":zone.identifier:$data"].contains(name.lowercased()) { return true }
        } while FindNextStreamW(search, &stream)
        return false
        #else
        fgetxattr(descriptor, XATTR_RESOURCEFORK_NAME, nil, 0, 0, 0) > 0
        #endif
    }

    /// Another name of this very file lies somewhere, so taking one away frees nothing.
    public var hasOtherNames: Bool {
        #if os(Windows)
        file.linkCount > 1
        #else
        var info = stat()
        return fstat(descriptor, &info) == 0 && info.st_nlink > 1
        #endif
    }

    #if os(macOS)
    deinit { close(descriptor) }
    #endif

    /// Fills `buffer` from `offset` on and returns how much there was: less than the buffer only at the end of the file,
    /// nil when it could not be read.
    public func read(at offset: UInt64, into buffer: UnsafeMutableRawBufferPointer) -> Int? {
        var filled = 0
        while filled < buffer.count {
            let position = offset + UInt64(filled), space = buffer.baseAddress! + filled
            #if os(Windows)
            var place = OVERLAPPED(), count: DWORD = 0
            place.Offset = DWORD(truncatingIfNeeded: position)
            place.OffsetHigh = DWORD(truncatingIfNeeded: position >> 32)
            guard ReadFile(file.handle, space, DWORD(buffer.count - filled), &count, &place) else {
                // ERROR_HANDLE_EOF.
                return GetLastError() == 38 ? filled : nil
            }
            #else
            let count = pread(descriptor, space, buffer.count - filled, off_t(position))
            if count < 0 && errno == EINTR { continue }
            guard count >= 0 else { return nil }
            #endif
            guard count > 0 else { return filled }
            filled += Int(count)
        }
        return filled
    }

    /// Whether `one` and `other` are two files, not two names of one, that hold exactly the same bytes, and that are both
    /// still in their places at the end. False when either can't be read, has a resource fork, which this does not read, or
    /// when `one` is not the file `identity` says, and when the task is cancelled.
    public static func areCopies(_ one: URL, _ other: URL, identity: FileIdentity? = nil) -> Bool {
        areCopies(one, other, identity: identity) {}
    }

    /// `afterOpening` lets a test change something at a moment that is otherwise too short to hit.
    static func areCopies(_ one: URL, _ other: URL, identity: FileIdentity?, afterOpening: () -> Void) -> Bool {
        guard let a = FileBytes(one, isSteady: true), let b = FileBytes(other, isSteady: true), a.identity == identity ?? a.identity,
              a.identity != b.identity, a.size == b.size, !a.hasSecondPart, !b.hasSecondPart else { return false }
        afterOpening()
        let step = 1 << 20
        let buffers = UnsafeMutableRawBufferPointer.allocate(byteCount: step * 2, alignment: 16)
        defer { buffers.deallocate() }
        let first = UnsafeMutableRawBufferPointer(rebasing: buffers[..<step]), second = UnsafeMutableRawBufferPointer(rebasing: buffers[step...])
        var offset: UInt64 = 0
        while true {
            guard !Task.isCancelled, let count = a.read(at: offset, into: first), count == b.read(at: offset, into: second),
                  memcmp(first.baseAddress!, second.baseAddress!, count) == 0 else { return false }
            offset += UInt64(count)
            if count < step { return offset == a.size && a.isStill(at: one) && b.isStill(at: other) }
        }
    }
}

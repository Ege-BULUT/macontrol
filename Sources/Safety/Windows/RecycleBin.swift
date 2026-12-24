import Foundation
import MacontrolCore
import WinSDK

/// The Recycle Bin of one drive, written the way Explorer writes it: each item is renamed to `$R<name>` in the user's own
/// folder of `$Recycle.Bin`, beside a small `$I<name>` that says where it came from. Explorer lists, restores and empties
/// such items as its own.
///
/// Not `SHFileOperation`: it deletes for good, without asking, what does not fit the bin or has a path over 260
/// characters. A rename on the same drive cannot delete anything; it works or changes nothing.
struct RecycleBin {
    let folder: String

    /// The bin of the drive `path` (a real path, `C:/…`) is on.
    init(for path: String) throws {
        folder = "\(path.prefix(2))/$Recycle.Bin/\(try Self.accountID())"
        guard (try? WindowsFile(folder)) == nil else { return }
        // Explorer makes this folder, with the right owner and icon, the first time the account deletes something here.
        // An empty file of macontrol's own is that first thing.
        let first = URL(fileURLWithPath: path.parentPath + "/").appendingPathComponent("macontrol \(UUID().uuidString.prefix(8)).tmp")
        try Data().write(to: first, options: .withoutOverwriting)
        let names = Array(first.path.replacingOccurrences(of: "/", with: "\\").utf16) + [0, 0]
        names.withUnsafeBufferPointer { names in
            var operation = SHFILEOPSTRUCTW()
            operation.wFunc = 3  // FO_DELETE
            operation.pFrom = names.baseAddress
            operation.fFlags = 0x40 | 0x4 | 0x10 | 0x400  // to the bin, and nothing on screen
            _ = SHFileOperationW(&operation)
        }
        _ = try WindowsFile(folder)
    }

    /// Moves the open `item`, now at `path`, into the bin, and returns where it is.
    func take(_ item: WindowsFile, from path: String, size: UInt64) throws -> String {
        let name = path.lastPathPart, dot = name.lastIndex(of: ".")
        let ending = dot.map { $0 > name.startIndex ? String(name[$0...]) : "" } ?? ""
        let id = String((0..<6).map { _ in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789".randomElement()! }) + ending
        // The note first: an item without one would be lost to Explorer.
        let note = "\(folder)/$I\(id)"
        try Self.note(path: path, size: size, date: Date()).write(to: URL(fileURLWithPath: note), options: .withoutOverwriting)
        do {
            try item.move(to: "\(folder)/$R\(id)")
        } catch {
            Self.deleteNote(note)
            throw error
        }
        return "\(folder)/$R\(id)"
    }

    /// Puts the item at `trashed` back at `original`, if it is still the same object and nothing is there now.
    static func putBack(_ trashed: String, to original: String, identity: FileIdentity) throws(PutBackProblem) {
        guard let item = try? WindowsFile(trashed, access: WindowsFile.readAttributes | WindowsFile.delete), item.identity == identity else { throw .notInTrash }
        guard let folder = try? WindowsFile(original.parentPath + "/", followingLinks: true), folder.isFolder else { throw .folderGone }
        guard let real = try? folder.path(), real.lowercased() == original.parentPath.lowercased() || real.lowercased() == original.parentPath.lowercased() + "/" else {
            throw .folderIsLink
        }
        guard (try? WindowsFile(original)) == nil else { throw .placeTaken }
        do { try item.move(to: original) } catch { throw .other(error.localizedDescription) }
        let name = trashed.lastPathPart
        if name.hasPrefix("$R") { deleteNote("\(trashed.parentPath)/$I\(name.dropFirst(2))") }
    }

    enum PutBackProblem: Error {
        case notInTrash, folderGone, folderIsLink, placeTaken
        case other(String)

        var words: String {
            switch self {
            case .notInTrash: "It is no longer in the \(Here.trash)."
            case .folderGone: "The folder it came from no longer exists."
            case .folderIsLink: "A folder it came from was replaced by a link."
            case .placeTaken: "Something else is at its original location now."
            case .other(let message): message
            }
        }
    }

    /// Explorer's `$I` file: version 2, the size, when it was deleted, and the old path with its length.
    static func note(path: String, size: UInt64, date: Date) -> Data {
        let name = Array(path.replacingOccurrences(of: "/", with: "\\").utf16) + [0]
        var data = Data()
        func append<T>(_ value: T) { withUnsafeBytes(of: value) { data.append(contentsOf: $0) } }
        append(Int64(2))
        append(Int64(clamping: size))
        append(date.windowsTicks)
        append(UInt32(name.count))
        name.forEach(append)
        return data
    }

    /// Only ever the note macontrol wrote for an item that is not, or no longer, in the bin.
    private static func deleteNote(_ path: String) {
        guard path.lastPathPart.hasPrefix("$I"), path.contains("/$Recycle.Bin/") else { return }
        _ = path.windowsPath.withCString(encodedAs: UTF16.self) { DeleteFileW($0) }
    }

    /// This account's security id, `S-1-5-21-…`, which names its folder in every bin.
    static func accountID() throws -> String {
        var token: HANDLE?
        guard OpenProcessToken(GetCurrentProcess(), 0x8, &token), let token else { throw WindowsError() }
        defer { CloseHandle(token) }
        let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: 256, alignment: 8)
        defer { buffer.deallocate() }
        var length: DWORD = 0
        // TOKEN_USER starts with a pointer to the id: revision, count, six bytes of authority, then `count` numbers.
        guard GetTokenInformation(token, TokenUser, buffer.baseAddress, 256, &length) else { throw WindowsError() }
        guard let id = buffer.load(as: UnsafeRawPointer?.self) else { throw WindowsError(code: 1337) }
        let count = Int(id.load(fromByteOffset: 1, as: UInt8.self))
        let authority = (2..<8).reduce(UInt64(0)) { $0 << 8 | UInt64(id.load(fromByteOffset: $1, as: UInt8.self)) }
        let numbers = (0..<count).map { String(id.loadUnaligned(fromByteOffset: 8 + $0 * 4, as: UInt32.self)) }
        return (["S", "1", String(authority)] + numbers).joined(separator: "-")
    }
}

extension WindowsFile {
    /// Moves it to `path` on the same drive. Never replaces anything, and never copies.
    fileprivate func move(to path: String) throws {
        let name = Array(path.windowsPath.utf16), nameBytes = name.count * 2
        // FILE_RENAME_INFO: do not replace, no root folder, the name's length in bytes, the name.
        let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: 24 + nameBytes, alignment: 8)
        defer { buffer.deallocate() }
        _ = buffer.initializeMemory(as: UInt8.self, repeating: 0)
        buffer.storeBytes(of: UInt32(nameBytes), toByteOffset: 16, as: UInt32.self)
        name.withUnsafeBytes { UnsafeMutableRawBufferPointer(rebasing: buffer[20..<(20 + nameBytes)]).copyMemory(from: $0) }
        guard SetFileInformationByHandle(handle, FileRenameInfo, buffer.baseAddress, UInt32(buffer.count)) else { throw WindowsError() }
    }
}

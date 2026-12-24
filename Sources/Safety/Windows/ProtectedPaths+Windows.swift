import Foundation
import MacontrolCore
import WinSDK

/// Where macontrol refuses to delete on Windows, checked before any button is enabled and again at delete time, on the
/// path the open file itself reports: a link, a short name or another case cannot spell a way around it.
public enum ProtectedPaths {
    public static func refusal(
        for url: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser, cloudConfirmed: Bool = false
    ) -> RefusalReason? {
        do {
            let item: WindowsFile
            do {
                // Opened for renaming, which is what moving it takes, so "not yours to move" shows before the question.
                item = try WindowsFile(url.path, access: WindowsFile.readAttributes | WindowsFile.delete)
            } catch let error as WindowsError where error.isInUse {
                // Open in a program now, perhaps not when it goes. The move itself says so if it still is.
                item = try WindowsFile(url.path)
            }
            return ProtectionPolicy(home: home, journal: TrashService.defaultJournalURL).refusal(item, cloudConfirmed: cloudConfirmed)
        } catch {
            return refusal(for: error)
        }
    }

    /// Nothing is ever deleted for good on Windows, so there is no exception to list.
    public static func trashOnlyReason(for url: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> String? { nil }

    static func refusal(for error: any Error) -> RefusalReason {
        (error as? WindowsError)?.isMissing == true ? .missing : .needsAdministrator
    }
}

/// The rules for one home folder, built once per batch.
struct ProtectionPolicy: Sendable {
    /// At the top of any drive: Windows itself, installed programs, and every drive's own bookkeeping.
    static let driveFolders: Set = [
        "windows", "program files", "program files (x86)", "programdata", "$recycle.bin", "system volume information", "recovery", "boot", "efi",
        "$winreagent", "$windows.~bt", "$windows.~ws", "$sysreset", "config.msi", "msocache", "perflogs", "documents and settings",
    ]

    /// Relative to home. Never moved, nor any folder that holds one. What is inside them may be.
    static let homeRoots = [
        "Desktop", "Documents", "Downloads", "Pictures", "Music", "Videos", "Saved Games", "Favorites", "Links", "Contacts", "Searches", "3D Objects",
        "AppData/Local/Temp", "AppData/Local/Packages", "AppData/Local/Programs", "AppData/Local/Microsoft", "AppData/LocalLow", "AppData/Roaming/Microsoft",
    ]

    /// Relative to home. Nothing at or inside these is ever moved: keys, saved passwords, and Windows' own state.
    static let homeNeverTouch = [
        ".ssh", ".gnupg",
        "AppData/Roaming/Microsoft/Credentials", "AppData/Roaming/Microsoft/Crypto", "AppData/Roaming/Microsoft/Protect",
        "AppData/Roaming/Microsoft/SystemCertificates", "AppData/Roaming/Microsoft/Vault", "AppData/Roaming/Microsoft/Windows",
        "AppData/Local/Microsoft/Credentials", "AppData/Local/Microsoft/IdentityCache", "AppData/Local/Microsoft/OneAuth", "AppData/Local/Microsoft/OneDrive",
        "AppData/Local/Microsoft/TokenBroker", "AppData/Local/Microsoft/Vault", "AppData/Local/Microsoft/Windows", "AppData/Local/Microsoft/WindowsApps",
    ]

    /// How a cloud provider's folder in the home folder starts. Deleting there deletes on every device.
    static let cloudFolders = ["onedrive", "dropbox", "google drive", "my drive", "iclouddrive", "icloudphotos", "box"]

    // Everything lowercased: Windows ignores case, and a false refusal is the safe mistake.
    private let home: String
    private let rootsAndTheirAncestors: Set<String>
    private let neverTouch: [String]
    private let cloud: Set<String>

    init(home: URL, journal: URL) {
        func real(_ path: String) -> String { ((try? WindowsFile(path, followingLinks: true).path()) ?? path.replacingOccurrences(of: "\\", with: "/")).lowercased() }
        let home = real(home.path), state = real(journal.deletingLastPathComponent().path)
        var closure = Set<String>()
        for root in [home, state] + Self.homeRoots.map({ home + "/" + $0.lowercased() }) {
            var path = root
            while !path.isEmpty, closure.insert(path).inserted { path = path.parentPath }
        }
        self.home = home
        rootsAndTheirAncestors = closure
        neverTouch = Self.homeNeverTouch.map { home + "/" + $0.lowercased() } + [state] + ["SystemRoot", "ProgramFiles", "ProgramFiles(x86)", "ProgramData"].compactMap(Here.environment).map(real)
        // OneDrive can sit anywhere, and says where.
        cloud = Set(["OneDrive", "OneDriveConsumer", "OneDriveCommercial"].compactMap(Here.environment).filter { !$0.isEmpty }.map(real))
    }

    /// `item` must be open: the answer is about that object, whatever its old path names by now.
    func refusal(_ item: WindowsFile, cloudConfirmed: Bool) -> RefusalReason? {
        guard let path = try? item.path() else { return .missing }
        if let location = protectedLocation(path) { return .protectedLocation(location) }
        if item.attributes & 0x4 != 0 { return .systemProtected }
        // Read-only on a folder means something else to Windows: it has a custom icon or name.
        if item.attributes & 0x1 != 0, !item.isFolder { return .locked }
        if !cloudConfirmed, isInCloud(path) || item.attributes & 0x44_1000 != 0 { return .needsCloudConfirmation }
        return nil
    }

    /// The place `path` is, holds, or lies in that macontrol never moves, or nil.
    func protectedLocation(_ path: String) -> String? {
        let lowered = path.lowercased(), parts = lowered.split(separator: "/").map(String.init)
        // A network share, a drive without a letter, or a whole drive.
        guard parts.count >= 2, lowered.dropFirst().hasPrefix(":/") else { return path }
        let drive = String(path.prefix(2))
        guard Self.keepsIdentities(drive) else { return "anything on \(drive), a drive without a \(Here.trash) of its own" }
        if Self.driveFolders.contains(parts[1]) { return "\(drive)/\(parts[1])" }
        if rootsAndTheirAncestors.contains(lowered) { return path }
        // Every other account, and what they share.
        let accounts = home.parentPath
        if lowered.hasPrefix(accounts + "/"), !lowered.hasPrefix(home + "/") { return path }
        if let place = neverTouch.first(where: { lowered == $0 || lowered.hasPrefix($0 + "/") || $0.hasPrefix(lowered + "/") }) { return place }
        // The registry of this account.
        if lowered.hasPrefix(home + "/ntuser.") { return path }
        // A cloud folder itself, and the Windows folders OneDrive can take over.
        if let root = cloudRoot(lowered), lowered == root || ["desktop", "documents", "pictures"].contains(where: { lowered == root + "/" + $0 }) { return path }
        return nil
    }

    private func cloudRoot(_ lowered: String) -> String? {
        if let root = cloud.first(where: { lowered == $0 || lowered.hasPrefix($0 + "/") }) { return root }
        guard lowered.hasPrefix(home + "/"), let top = lowered.dropFirst(home.count + 1).split(separator: "/").first else { return nil }
        // "OneDrive - Contoso" and "Dropbox (Personal)", not "onedriver".
        return Self.cloudFolders.contains { top == $0 || top.hasPrefix($0 + " ") } ? home + "/" + top : nil
    }

    func isInCloud(_ path: String) -> Bool { cloudRoot(path.lowercased()) != nil }

    /// A built-in or attached disk with NTFS or ReFS. Others have no Recycle Bin, or number their files anew.
    private static func keepsIdentities(_ drive: String) -> Bool {
        (drive + "\\").withCString(encodedAs: UTF16.self) { root in
            guard GetDriveTypeW(root) == 3 else { return false }
            var system = [UInt16](repeating: 0, count: 32)
            guard GetVolumeInformationW(root, nil, 0, nil, nil, nil, &system, 32) else { return false }
            return ["NTFS", "ReFS"].contains(String(decoding: system.prefix { $0 != 0 }, as: UTF16.self))
        }
    }
}

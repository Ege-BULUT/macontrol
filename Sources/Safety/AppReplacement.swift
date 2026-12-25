#if os(macOS)
import Darwin
import Foundation
import MacontrolCore
import Security

/// Puts a downloaded macontrol in the place of the one that is running. What was downloaded counts for nothing until its
/// signature says that it is macontrol: the release list, the address and the file could all come from someone else.
public enum AppReplacement {
    public enum Failure: Error, Equatable {
        case notUnpacked
        /// Not signed as this macontrol is, or changed since.
        case notOurs
        case wrongVersion
        /// The app's folder can't be changed, `errno` says why.
        case notReplaced(Int32)
    }

    /// What macOS asks of a program to take it for the one that is running, in the words of its signature. A build
    /// without a certificate names its own hash there, which no other build has, so it never replaces itself.
    public static func ownRequirement() -> String? {
        var own: SecCode?
        var code: SecStaticCode?
        var requirement: SecRequirement?
        var text: CFString?
        guard SecCodeCopySelf([], &own) == errSecSuccess, let own,
              SecCodeCopyStaticCode(own, [], &code) == errSecSuccess, let code,
              SecCodeCopyDesignatedRequirement(code, [], &requirement) == errSecSuccess, let requirement,
              SecRequirementCopyString(requirement, [], &text) == errSecSuccess
        else { return nil }
        return text as String?
    }

    /// Unpacks `zip`, checks the app in it and swaps it with `app` in one step: there is never no app, or half of one.
    /// The old one stays in a temporary folder, which macOS empties.
    public static func install(_ zip: URL, over app: URL, version: ReleaseNumber, requirement: String) throws {
        let staging = try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        let ditto = Process()
        ditto.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        ditto.arguments = ["-x", "-k", zip.path, staging.path]
        ditto.standardError = FileHandle.nullDevice
        try ditto.run()
        ditto.waitUntilExit()
        let new = staging.appendingPathComponent("Macontrol.app")
        var status = stat()
        guard ditto.terminationStatus == 0, lstat(new.path, &status) == 0, status.st_mode & S_IFMT == S_IFDIR else { throw Failure.notUnpacked }
        guard isSigned(new, as: requirement) else { throw Failure.notOurs }
        // Read after the signature, which covers it. An older release is signed too, and may have a hole that is known by now.
        let info = NSDictionary(contentsOf: new.appendingPathComponent("Contents/Info.plist"))
        guard info?["CFBundleShortVersionString"] as? String == version.description else { throw Failure.wrongVersion }
        guard renamex_np(new.path, app.path, UInt32(RENAME_SWAP)) == 0 else { throw Failure.notReplaced(errno) }
    }

    /// Every file in the bundle is read and compared with the signature, the programs inside it too.
    static func isSigned(_ app: URL, as text: String) -> Bool {
        var code: SecStaticCode?
        var requirement: SecRequirement?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess, let requirement
        else { return false }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate)
        return SecStaticCodeCheckValidity(code, flags, requirement) == errSecSuccess
    }
}
#endif

import Foundation
import MacontrolCore
import Testing
import TestSupport
@testable import Safety

/// Made-up apps in a temporary folder, signed without a certificate. `identifier` stands for the certificate here.
@Suite struct AppReplacementTests {
    let folder: URL
    let app: URL
    let requirement = #"identifier "dev.example.app""#

    init() throws {
        folder = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("AppReplacement-" + UUID().uuidString)
        app = folder.appendingPathComponent("Applications/Macontrol.app")
        try Self.makeApp(at: app, version: "0.3.1")
    }

    private static func run(_ tool: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        try #require(process.terminationStatus == 0)
    }

    private static func makeApp(at app: URL, version: String, identifier: String = "dev.example.app") throws {
        let contents = app.appendingPathComponent("Contents")
        for name in ["MacOS", "Resources"] { try FileManager.default.createDirectory(at: contents.appendingPathComponent(name), withIntermediateDirectories: true) }
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/usr/bin/true"), to: contents.appendingPathComponent("MacOS/Macontrol"))
        try Data("words".utf8).write(to: contents.appendingPathComponent("Resources/words.txt"))
        let info: NSDictionary = ["CFBundleIdentifier": identifier, "CFBundleExecutable": "Macontrol", "CFBundlePackageType": "APPL", "CFBundleShortVersionString": version]
        try info.write(to: contents.appendingPathComponent("Info.plist"))
        try run("/usr/bin/codesign", "--force", "--sign", "-", app.path)
    }

    private func zip(version: String = "0.4.0", identifier: String = "dev.example.app", change: (URL) throws -> Void = { _ in }) throws -> URL {
        let new = folder.appendingPathComponent(UUID().uuidString).appendingPathComponent("Macontrol.app")
        try Self.makeApp(at: new, version: version, identifier: identifier)
        try change(new)
        let zip = new.deletingLastPathComponent().appendingPathComponent("Macontrol.zip")
        try Self.run("/usr/bin/ditto", "-c", "-k", "--keepParent", new.path, zip.path)
        return zip
    }

    private var installed: String? { NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String }

    private func install(_ zip: URL, version: String = "0.4.0") throws {
        try AppReplacement.install(zip, over: app, version: #require(ReleaseNumber(version)), requirement: requirement)
    }

    @Test func aNewVersionTakesTheOldOnesPlace() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try install(zip())
        #expect(installed == "0.4.0")
        #expect(AppReplacement.isSigned(app, as: requirement))
    }

    /// Without the signature check, whoever can change the download runs what they like, with Full Disk Access.
    @Test func anAppThatIsNotOursStaysOut() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(throws: AppReplacement.Failure.notOurs) { try install(zip(identifier: "dev.example.other")) }
        #expect(throws: AppReplacement.Failure.notOurs) {
            try install(zip { try Data("other words".utf8).write(to: $0.appendingPathComponent("Contents/Resources/words.txt")) })
        }
        #expect(throws: AppReplacement.Failure.notOurs) {
            try install(zip { try FileManager.default.removeItem(at: $0.appendingPathComponent("Contents/_CodeSignature")) })
        }
        #expect(installed == "0.3.1")
    }

    /// Without the version check, an old signed release with a known hole could be passed off as the new one.
    @Test func anOlderReleaseUnderANewNameStaysOut() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(throws: AppReplacement.Failure.wrongVersion) { try install(zip(version: "0.2.0")) }
        #expect(installed == "0.3.1")
    }

    @Test func aFileThatIsNoAppStaysOut() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("page.zip")
        try Data("<html>".utf8).write(to: file)
        #expect(throws: AppReplacement.Failure.notUnpacked) { try install(file) }
        let link = try zip { app in
            let real = app.deletingLastPathComponent().appendingPathComponent("Other.app")
            try FileManager.default.moveItem(at: app, to: real)
            try FileManager.default.createSymbolicLink(at: app, withDestinationURL: real)
        }
        #expect(throws: AppReplacement.Failure.notUnpacked) { try install(link) }
        #expect(installed == "0.3.1")
    }

    @Test func aFolderThatCantBeChangedKeepsTheOldApp() throws {
        let parent = app.deletingLastPathComponent().path
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: parent)
            try? FileManager.default.removeItem(at: folder)
        }
        let new = try zip()
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: parent)
        #expect(throws: AppReplacement.Failure.notReplaced(EACCES)) { try install(new) }
        #expect(installed == "0.3.1")
    }

    /// A test run is signed without a certificate, so nothing else can pass for it.
    @Test func aBuildWithoutACertificateNamesOnlyItself() throws {
        #expect(!AppReplacement.isSigned(app, as: AppReplacement.ownRequirement() ?? "never"))
    }
}

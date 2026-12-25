import Foundation
import MacontrolCore
@testable import MacontrolUI
@testable import Safety
import Testing
import WinSDK

/// Swapping in a new version on real Windows, with a small package signed by a key made for this test.
@Suite struct UpdateTests {
    static let key = Data(base64Encoded: "xTe3IJ1qC6oUP7Z6XfjPASRDt04ebDbYpRU47yyqEa8KSO1wGHIWFtP1kBY0f9Ey7j0q8bDqwR3lWgqekwts7QjzZatlh3sA2pZBQ7G9yUwgyKeRJl4xSwlYtnpPrIBZEd+mvisa/T52K+lBNqslrxTe/0KwWYK1Gozw2pTzuYD9qJwDVuK+5QQkUawztN9dX8j9FKd2MXGH2yDFT7zH6mDoO0Z7i05FGEIee3wGeCx2XPfSzzyonx6y3gsRN1OP+giQDgx7+4h/6Po35LYrOUS/xt17pXsmkbTATnryiMGbwd34MOtTCAcLj2i1GxedX5DNajieFLcWDAvjy+smoQ==")!
    /// `mctl-0.5.0-windows-x86_64` with `mctl.exe` ("new program"), `version.txt` and `skills/SKILL.md` ("new skill").
    static let zip = Data(base64Encoded: "UEsDBAoAAAAAABdWmV0AAAAAAAAAAAAAAAAaAAAAbWN0bC0wLjUuMC13aW5kb3dzLXg4Nl82NC9QSwMECgAAAAAAF1aZXVan3jwLAAAACwAAACIAAABtY3RsLTAuNS4wLXdpbmRvd3MteDg2XzY0L21jdGwuZXhlbmV3IHByb2dyYW1QSwMECgAAAAAAF1aZXQAAAAAAAAAAAAAAACEAAABtY3RsLTAuNS4wLXdpbmRvd3MteDg2XzY0L3NraWxscy9QSwMECgAAAAAAF1aZXb4Y31wJAAAACQAAACkAAABtY3RsLTAuNS4wLXdpbmRvd3MteDg2XzY0L3NraWxscy9TS0lMTC5tZG5ldyBza2lsbFBLAwQKAAAAAAAXVpldbYmQKAUAAAAFAAAAJQAAAG1jdGwtMC41LjAtd2luZG93cy14ODZfNjQvdmVyc2lvbi50eHQwLjUuMFBLAQIeAwoAAAAAABdWmV0AAAAAAAAAAAAAAAAaAAAAAAAAAAAAEADtQQAAAABtY3RsLTAuNS4wLXdpbmRvd3MteDg2XzY0L1BLAQIeAwoAAAAAABdWmV1Wp948CwAAAAsAAAAiAAAAAAAAAAEAAACkgTgAAABtY3RsLTAuNS4wLXdpbmRvd3MteDg2XzY0L21jdGwuZXhlUEsBAh4DCgAAAAAAF1aZXQAAAAAAAAAAAAAAACEAAAAAAAAAAAAQAO1BgwAAAG1jdGwtMC41LjAtd2luZG93cy14ODZfNjQvc2tpbGxzL1BLAQIeAwoAAAAAABdWmV2+GN9cCQAAAAkAAAApAAAAAAAAAAEAAACkgcIAAABtY3RsLTAuNS4wLXdpbmRvd3MteDg2XzY0L3NraWxscy9TS0lMTC5tZFBLAQIeAwoAAAAAABdWmV1tiZAoBQAAAAUAAAAlAAAAAAAAAAEAAACkgRIBAABtY3RsLTAuNS4wLXdpbmRvd3MteDg2XzY0L3ZlcnNpb24udHh0UEsFBgAAAAAFAAUAkQEAAFoBAAAAAA==")!
    static let signature = Data(base64Encoded: "Sm0uPyMlywzTowjovSYUy3LWaGwzssBObU1+S76sKDLWcV0QLKoyKs7mEgdGfhTQud7FgFYFC1ndBYMz3vheNLpcQr6bV5DsNgFXrvApk8IRzSrLfqjuym8pwws4U/eL4aebvl7kG38LEy7r4aEL8wyVq63xs1k+mBi6SFYCJC7rsm+woebn4XW101CeRzFG3ZavJv9pVHSAMO0YgWrHK2uvwLwncuqXtocN5Pr/3PDbP19BDpH5d1yEHNDQmQtrgfAbnIrZ40pVcwgXEHr85x3WXi/BbKOcjictylpzmb1fO5QIxCbO0e41EKCVBnAN/5csAFsVDxgj6Y6YcAqOYQ==")!

    let box: Sandbox
    var folder: URL { box.home.appendingPathComponent("Program Folder") }
    var download: URL { box.home.appendingPathComponent("download.zip") }

    init() throws {
        box = try Sandbox()
        for (name, text) in [("mctl.exe", "old program"), ("version.txt", "0.4.0"), ("skills/SKILL.md", "old skill"), ("mine.txt", "the user's own")] {
            try box.file("Program Folder/" + name)
            try Data(text.utf8).write(to: folder.appendingPathComponent(name))
        }
        try Self.zip.write(to: download)
    }

    private func text(_ name: String) -> String? { try? String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8) }
    private func install(_ version: String = "0.5.0", signature: Data = signature, key: Data = key) throws {
        try AppReplacement.install(download, signature: signature, over: folder, version: ReleaseNumber(version)!, key: key)
    }

    @Test func theNewFilesTakeTheOldOnesPlace() throws {
        try install()
        #expect(text("mctl.exe") == "new program" && text("version.txt") == "0.5.0" && text("skills/SKILL.md") == "new skill")
        #expect(text("previous/mctl.exe") == "old program" && text("previous/skills/SKILL.md") == "old skill")
        #expect(text("mine.txt") == "the user's own")
        // The next update finds the folder of this one, and puts it in the Recycle Bin.
        try install()
        #expect(text("mctl.exe") == "new program" && text("previous/mctl.exe") == "new program")
    }

    /// What Windows does to the files of a running program: they can be renamed, and that is all.
    @Test func aRunningProgramCanBeReplaced() throws {
        let program = folder.appendingPathComponent("mctl.exe"), system = try #require(ProcessInfo.processInfo.environment.first { $0.key.lowercased() == "systemroot" }?.value)
        try FileManager.default.removeItem(at: program)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: system + "/System32/PING.EXE"), to: program)
        let running = Process()
        running.executableURL = program
        running.arguments = ["-n", "30", "127.0.0.1"]
        running.standardOutput = FileHandle.nullDevice
        try running.run()
        defer { running.terminate() }
        try install()
        #expect(text("mctl.exe") == "new program" && running.isRunning)
        // It runs from `previous` now. Windows lets that folder go to the Recycle Bin all the same, so the next update works too.
        try install()
        #expect(text("mctl.exe") == "new program" && text("previous/mctl.exe") == "new program" && running.isRunning)
    }

    @Test func onlyOurSignatureCounts() throws {
        #expect(AppReplacement.isSigned(Self.zip, by: Self.key, signature: Self.signature))
        #expect(!AppReplacement.isSigned(Self.zip, by: AppReplacement.key, signature: Self.signature))
        #expect(!AppReplacement.isSigned(Self.zip + [0], by: Self.key, signature: Self.signature))
        #expect(!AppReplacement.isSigned(Self.zip, by: Self.key, signature: Data()))
        #expect(!AppReplacement.isSigned(Self.zip, by: Self.key, signature: Data(repeating: 0, count: 256)))
        #expect(throws: AppReplacement.Failure.notOurs) { try install(key: AppReplacement.key) }
        #expect(text("mctl.exe") == "old program" && text("previous/mctl.exe") == nil)
    }

    /// The signature is real, but the release says it is another version than the one inside.
    @Test func anOldReleaseUnderANewNameStaysOut() throws {
        #expect(throws: AppReplacement.Failure.wrongVersion) { try install("0.6.0") }
        #expect(text("mctl.exe") == "old program" && text("skills/SKILL.md") == "old skill")
    }

    /// The last of the files can't be moved, because someone holds it without sharing: the others go back.
    @Test func aFileThatCantBeMovedPutsEverythingBack() throws {
        for name in ["mctl.exe", "version.txt", "skills/SKILL.md"] {
            let held = try WindowsFile(folder.appendingPathComponent(name).path, access: 0x8000_0000, sharing: 1)
            #expect(throws: AppReplacement.Failure.self, "\(name)") { try install() }
            #expect(text("mctl.exe") == "old program" && text("version.txt") == "0.4.0" && text("skills/SKILL.md") == "old skill", "\(name)")
            _ = held.size
        }
    }

    /// The tests' own build has no version.txt beside it.
    @Test func aBuildThatIsNoReleaseLooksNowhere() async {
        let isReady = await UpdateModel.live().canCheck
        #expect(!isReady)
    }
}

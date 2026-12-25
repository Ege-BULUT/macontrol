import Foundation
import Testing
@testable import MacontrolCore

@Suite struct UpdatesTests {
    private func release(_ tag: String, file: String, from: String? = nil, draft: Bool = false, prerelease: Bool = false) -> [String: Any] {
        ["tag_name": tag, "draft": draft, "prerelease": prerelease,
         "assets": [["name": file, "size": 7, "browser_download_url": from ?? UpdateFeed.files + tag + "/" + file]]]
    }

    private func newest(_ releases: [[String: Any]], after current: String = "0.3.1") throws -> String? {
        let data = try JSONSerialization.data(withJSONObject: releases)
        return try UpdateFeed.newest(in: data, after: #require(ReleaseNumber(current))) { "Macontrol-\($0).zip" }?.version.description
    }

    @Test func numbersCompareAsNumbers() throws {
        #expect(try #require(ReleaseNumber("0.10.0")) > #require(ReleaseNumber("0.9.9")))
        for text in ["", "1", "1.2", "1.2.3.4", "1.2.x", "1.2.3-rc.1", "1..2", "-1.2.3", "1.2.٣", "99999999999999999999.0.0"] { #expect(ReleaseNumber(text) == nil) }
    }

    @Test func theNewestReleaseWithItsFileWins() throws {
        #expect(try newest([
            release("android-v0.9.0", file: "Macontrol-0.9.0.zip"),
            release("v0.4.0", file: "Macontrol-0.4.0.zip"),
            release("v0.10.0", file: "Macontrol-0.10.0.zip"),
            release("v0.11.0", file: "mctl-0.11.0-windows-x86_64.zip"),
        ]) == "0.10.0")
        #expect(try newest([release("v0.3.1", file: "Macontrol-0.3.1.zip"), release("v0.3.0", file: "Macontrol-0.3.0.zip")]) == nil)
    }

    @Test func draftsAndCandidatesAreNotOffered() throws {
        #expect(try newest([
            release("v0.4.0", file: "Macontrol-0.4.0.zip", draft: true),
            release("v0.5.0", file: "Macontrol-0.5.0.zip", prerelease: true),
            release("v0.6.0-rc.1", file: "Macontrol-0.6.0-rc.1.zip"),
        ]) == nil)
    }

    /// Without the check, an answer from someone in between could send the download anywhere.
    @Test func aFileFromAnotherPlaceIsNotOffered() throws {
        for address in ["https://example.com/Macontrol-0.4.0.zip", "http://github.com/Ege-BULUT/macontrol/releases/download/v0.4.0/Macontrol-0.4.0.zip",
                        UpdateFeed.files + "v0.3.0/Macontrol-0.4.0.zip", UpdateFeed.files + "v0.4.0/../../../../../other/Macontrol-0.4.0.zip"] {
            #expect(try newest([release("v0.4.0", file: "Macontrol-0.4.0.zip", from: address)]) == nil)
        }
    }

    @Test func anAnswerThatIsNoListOfReleasesIsAnError() {
        #expect(throws: (any Error).self) { try UpdateFeed.newest(in: Data(#"{"message":"API rate limit exceeded"}"#.utf8), after: ReleaseNumber("0.3.1")!) { "\($0)" } }
    }
}

import Foundation
import MacontrolCore
import Safety
import Testing
@testable import MacontrolUI

@Suite struct UpdateModelTests {
    /// Counts what the model asks for. No network, and nothing is replaced.
    final class Outside {
        var asked = 0, installed: [String] = [], restarts = 0
        var newest: String? = "0.4.0"
        var failure: (any Error)?

        var source: UpdateModel.Source {
            UpdateModel.Source(
                releases: { [self] in
                    asked += 1
                    guard let newest else { throw URLError(.notConnectedToInternet) }
                    let file = "Macontrol-\(newest).zip"
                    return try JSONSerialization.data(withJSONObject: [["tag_name": "v" + newest, "draft": false, "prerelease": false, "assets": [
                        ["name": file, "size": 7_900_000, "browser_download_url": "https://github.com/Ege-BULUT/macontrol/releases/download/v\(newest)/\(file)"],
                    ]]])
                },
                install: { [self] in
                    if let failure { throw failure }
                    installed.append($0.version.description)
                },
                restart: { [self] in restarts += 1 }
            )
        }
    }

    let outside = Outside()
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("UpdateModelTests-" + UUID().uuidString)

    private func model(_ current: String = "0.3.1") -> UpdateModel {
        UpdateModel(current: ReleaseNumber(current), store: folder.appendingPathComponent("updates.json"), source: outside.source)
    }

    @Test func aNewerVersionIsInstalledOnlyWhenAsked() async {
        defer { try? FileManager.default.removeItem(at: folder) }
        let updates = model()
        await updates.check()
        #expect(updates.available?.version.description == "0.4.0")
        #expect(outside.installed.isEmpty && outside.restarts == 0)
        await updates.install()
        #expect(outside.installed == ["0.4.0"] && outside.restarts == 1)
        await updates.install()
        #expect(outside.restarts == 1, "once is enough")
    }

    /// The notice outlives a restart without asking again, and goes once the new version runs.
    @Test func itIsDueOnceADay() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let updates = model()
        #expect(updates.isDue(Date()))
        await updates.check()
        let again = model()
        #expect(again.available != nil && !again.isDue(Date()))
        #expect(again.isDue(Date().addingTimeInterval(UpdateModel.interval + 1)))
        #expect(again.isDue(Date().addingTimeInterval(-3600)), "the clock was set back")
        #expect(model("0.4.0").available == nil)
    }

    /// However short ago the last look was. Coming back to the window is no start.
    @Test func everyStartLooksOnce() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        await model().check()
        let updates = model()
        for _ in 0..<2 {
            let following = Task { await updates.follow() }
            try await Task.sleep(for: .milliseconds(50))
            following.cancel()
        }
        #expect(outside.asked == 2)
    }

    /// Off means that no request leaves the Mac, not that the answer is hidden.
    @Test func switchedOffItAsksNothing() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        model().isOn = false
        let updates = model()
        let following = Task { await updates.follow() }
        try await Task.sleep(for: .milliseconds(50))
        following.cancel()
        #expect(outside.asked == 0)

        updates.isOn = true
        let other = Task { await updates.follow() }
        try await Task.sleep(for: .milliseconds(50))
        other.cancel()
        #expect(outside.asked == 1)
    }

    /// `swift run`, a test, a demo: no number to compare, so no request.
    @Test func aBuildThatIsNoReleaseAsksNothing() async {
        let updates = UpdateModel(current: nil, source: outside.source)
        await updates.check()
        #expect(outside.asked == 0 && !updates.isOn)
        #expect(!UpdateModel.live().canCheck)
        #expect(!AppModel.demo().updates.canCheck)
    }

    @Test func aFailureIsSaidAndNothingRestarts() async {
        defer { try? FileManager.default.removeItem(at: folder) }
        let updates = model()
        outside.newest = nil
        await updates.check()
        #expect(updates.problem != nil && !updates.isDue(Date()))
        outside.newest = "0.4.0"
        await updates.check()
        #expect(updates.problem == nil)
        outside.failure = AppReplacement.Failure.notOurs
        await updates.install()
        #expect(updates.problem?.contains("not signed as macontrol") == true)
        #expect(outside.restarts == 0 && updates.available != nil)
    }
}

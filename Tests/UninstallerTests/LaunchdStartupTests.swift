import Foundation
import MacontrolCore
import Testing
import TestSupport
@testable import Uninstaller

@Suite struct LaunchdStartupTests {
    let tmp: TemporaryDirectory
    /// What launchctl was asked to do.
    final class Calls: @unchecked Sendable {
        private let lock = NSLock()
        private var list: [String] = []
        func add(_ arguments: [String]) { lock.withLock { list.append(arguments.joined(separator: " ")) } }
        var all: [String] { lock.withLock { list } }
    }
    let calls = Calls()

    init() throws { tmp = try TemporaryDirectory() }

    func job(_ path: String, _ plist: [String: Any]) throws {
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0).write(to: tmp.file(path))
    }

    func startup(status: Int32 = 0, bootout: Int32 = 0, disabled: String = "") -> LaunchdStartup {
        let calls = calls
        return LaunchdStartup(home: tmp.url.appendingPathComponent("home"), root: tmp.url, runner: LaunchctlRunner { arguments in
            calls.add(arguments)
            return arguments[0] == "bootout" ? bootout : status
        } output: { _ in disabled }, uid: 501)
    }

    @Test func listsWhatStartsOnItsOwn() async throws {
        try tmp.file("Applications/Tool.app/Contents/MacOS/Tool")
        let tool = tmp.url.appendingPathComponent("Applications/Tool.app/Contents/MacOS/Tool").path
        try job("home/Library/LaunchAgents/a.plist", ["Label": "com.vendor.sync", "ProgramArguments": ["/nowhere/sync"], "RunAtLoad": true])
        try job("Library/LaunchAgents/b.plist", ["Label": "com.vendor.tool", "Program": tool, "StartInterval": 60])
        try job("Library/LaunchDaemons/c.plist", ["Label": "com.vendor.daemon", "Program": tool, "Disabled": true])
        try job("Library/LaunchDaemons/d.plist", ["Label": "com.apple.something", "Program": tool])
        try tmp.file("home/Library/LaunchAgents/broken.plist", size: 10)

        let items = await startup(disabled: """
            disabled services = {
            \t"com.vendor.sync" => disabled
            \t"com.vendor.other" => enabled
            }
            """).items()

        #expect(items.map(\.name) == ["com.vendor.sync", "Tool", "Tool"])
        #expect(items.map(\.when) == ["At startup, for you", "On a schedule, for everyone", "When something asks for it, for the whole Mac"])
        #expect(items.map(\.isOn) == [false, true, false])
        #expect(items.map(\.isMissing) == [true, false, false])
        #expect(items.map(\.control) == [.user, .user, .administrator])
    }

    /// Older versions of macOS print the value of "disabled" itself.
    @Test func readsBothSpellingsOfLaunchctl() {
        #expect(LaunchdStartup.overrides(in: "\"a\" => true\n\"b\" => false\n\"c\" => disabled\n\"d\" => enabled") == ["a": false, "b": true, "c": false, "d": true])
    }

    func item(_ label: String, control: StartupItem.Control = .user) -> StartupItem {
        StartupItem(id: "/tmp/x.plist", name: "X", label: label, program: nil, when: "", isOn: true, control: control)
    }

    @Test func offStaysOffAndStopsItNow() async throws {
        try await startup().set(item("com.vendor.sync"), false)
        #expect(calls.all == ["disable gui/501/com.vendor.sync", "bootout gui/501/com.vendor.sync"])
    }

    @Test func onStartsItAgainNowIfItCan() async throws {
        try await startup().set(item("com.vendor.sync"), true)
        #expect(calls.all == ["enable gui/501/com.vendor.sync", "bootstrap gui/501 /tmp/x.plist"])
    }

    @Test func saysWhenMacOSDidNotDoIt() async throws {
        await #expect(throws: StartupProblem("macOS did not switch it (launchctl 1).")) { try await startup(status: 1).set(item("a"), false) }
        #expect(calls.all == ["disable gui/501/a"])
        await #expect(throws: StartupProblem("It won't start again, but it is still running until you sign out.")) { try await startup(bootout: 1).set(item("a"), false) }
    }

    /// Without the check: a job's file whose label is `../system/x` or `com.apple.Finder` switches something else.
    @Test(arguments: ["", "../system/com.vendor", "com.apple.Finder"])
    func aLabelThatNamesSomethingElseIsRefused(label: String) async throws {
        await #expect(throws: StartupProblem.self) { try await startup().set(item(label), false) }
        await #expect(throws: StartupProblem.self) { try await startup().set(item("com.vendor", control: .administrator), false) }
        #expect(calls.all.isEmpty)
    }
}

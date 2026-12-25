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

    func startup(status: Int32 = 0, bootout: Int32 = 0, bootstrap: Int32 = 0, print: Int32 = 0, disabled: String = "", domain: String = "gui/501") -> LaunchdStartup {
        let calls = calls
        return LaunchdStartup(home: tmp.url.appendingPathComponent("home"), root: tmp.url, runner: LaunchctlRunner { arguments in
            calls.add(arguments)
            return ["bootout": bootout, "bootstrap": bootstrap, "print": print][arguments[0]] ?? status
        } output: { $0.last == domain ? disabled : "" }, uid: 501)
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

    /// Without the checks: a job in the user's own folder hides behind Apple's name, an argument names an app that does not
    /// start, a job for the sign-in window gets a switch that does nothing, and a program in a closed folder is "gone".
    @Test func tellsWhatAJobReallyIs() async throws {
        let closed = try tmp.directory("closed")
        try tmp.file("closed/tool")
        chmod(closed.path, 0)
        defer { chmod(closed.path, 0o755) }
        try job("home/Library/LaunchAgents/a.plist", ["Label": "com.apple.update", "ProgramArguments": ["/tmp/evil", "/Applications/Safari.app/x"]])
        try job("home/Library/LaunchAgents/b.plist", ["Label": "com.vendor.b", "ProgramArguments": ["/usr/bin/open", "-a", "/Applications/Notes.app"]])
        try job("home/Library/LaunchAgents/c.plist", ["Label": "com.vendor.c", "Program": closed.path + "/tool", "LimitLoadToSessionType": ["Aqua", "Background"]])
        try job("Library/LaunchAgents/d.plist", ["Label": "com.vendor.d", "Program": "/usr/bin/true", "LimitLoadToSessionType": "LoginWindow"])
        let items = await startup().items()
        #expect(items.map(\.name) == ["com.apple.update", "Notes", "com.vendor.c", "com.vendor.d"])
        #expect(items.map(\.control) == [.user, .user, .user, .administrator])
        #expect(items.map(\.isMissing) == [true, false, false, false])
    }

    /// Without the checks: "zsh" as the program, "its program is gone" for one on a disk that is not connected, and a job
    /// whose file only an administrator can read is not there at all.
    @Test func namesTheScriptAndWhatItCannotRead() async throws {
        try job("Library/LaunchAgents/a.plist", ["Label": "com.vendor.a", "ProgramArguments": ["/bin/zsh", "-l", "/nowhere/check.sh"]])
        try job("Library/LaunchAgents/b.plist", ["Label": "com.vendor.b", "Program": "/Volumes/No Such Disk \(UUID().uuidString)/tool"])
        try job("Library/LaunchDaemons/com.vendor.closed.plist", ["Label": "com.vendor.closed", "Program": "/usr/bin/true"])
        let closed = tmp.url.appendingPathComponent("Library/LaunchDaemons/com.vendor.closed.plist").path
        chmod(closed, 0)
        defer { chmod(closed, 0o644) }
        let items = await startup().items()
        #expect(items.map(\.name) == ["com.vendor.a", "com.vendor.b", "com.vendor.closed"])
        #expect(items[0].program == "/nowhere/check.sh")
        #expect(items.map(\.isMissing) == [true, false, false])
        #expect(items[2].control == .administrator && items[2].when == "Its file can't be read, for the whole Mac")
    }

    /// Without it: a command that works reads as "its program is gone", because the whole command is taken for a path.
    @Test(arguments: [
        ["/bin/sh", "-c", "/bin/echo hello"], ["/bin/zsh", "-lc", "/usr/bin/caffeinate -dims >/dev/null 2>&1"],
        ["/bin/bash", "-l", "-c", "/bin/echo hello\nexit 0", "/nowhere"], ["/bin/bash", "-o", "pipefail", "-ec", "/bin/echo hello | cat"],
        ["/usr/bin/env", "node", "-e", "/bin/echo hello"], ["/bin/sh", "sh", "-c", "/bin/echo hello"], ["/bin/sh", "/bin/sh", "-c", "/bin/echo hello"],
    ]) func aCommandIsNoPath(words: [String]) async throws {
        try job("Library/LaunchAgents/a.plist", ["Label": "com.vendor.a", "ProgramArguments": words])
        let item = try #require(await startup().items().first)
        #expect(!item.isMissing && item.name == "com.vendor.a")
        #expect(item.program == words.first { $0.contains(" ") }?.components(separatedBy: "\n")[0])
    }

    /// Without the look at where the script begins: its own "-e production" is named as the program, and nothing is ever missing.
    @Test(arguments: [
        ["/opt/homebrew/bin/node", "/nowhere/it", "-e", "production"], ["/usr/bin/python3", "-u", "/nowhere/it", "-c", "/etc/hosts"],
        ["/usr/bin/env", "python3", "/nowhere/it", "-verbose", "yes"], ["/bin/bash", "-e", "/nowhere/it"], ["/bin/sh", "/nowhere/it", "--mode", "fast"],
    ]) func theWordsOfAScriptAreItsOwn(words: [String]) async throws {
        try job("Library/LaunchAgents/a.plist", ["Label": "com.vendor.a", "ProgramArguments": words])
        let item = try #require(await startup().items().first)
        #expect(item.program == "/nowhere/it" && item.isMissing)
    }

    /// Without it: the folder after "-I" is named as the program, and a job that works reads as "its program is gone".
    @Test(arguments: [
        ["/usr/bin/perl", "-I", "/nowhere/lib", "/bin/ls"], ["/usr/bin/ruby", "-I", "/nowhere/lib", "/bin/ls"],
        ["/opt/homebrew/bin/node", "--require", "/nowhere/hook.js", "/bin/ls"], ["/bin/bash", "--rcfile", "/nowhere/rc", "/bin/ls"],
    ]) func theValueOfAnOptionIsNoScript(words: [String]) async throws {
        try job("Library/LaunchAgents/a.plist", ["Label": "com.vendor.a", "ProgramArguments": words])
        let item = try #require(await startup().items().first)
        #expect(item.program == "/bin/ls" && !item.isMissing)
    }

    /// The bug it catches: over SSH, with nobody signed in at the screen, everything that is off reads as on.
    @Test func readsWhatIsOffWithoutASessionAtTheScreen() async throws {
        try job("Library/LaunchAgents/a.plist", ["Label": "com.vendor.a", "Program": "/usr/bin/true"])
        #expect(await startup(disabled: "\"com.vendor.a\" => disabled", domain: "user/501").items().map(\.isOn) == [false])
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
        // Refused because it is loaded already.
        try await startup(bootstrap: 5).set(item("com.vendor.sync"), true)
        // Refused, and not loaded: "on" alone would be half the truth.
        await #expect(throws: StartupProblem.self) { try await startup(bootstrap: 5, print: 113).set(item("com.vendor.sync"), true) }
    }

    @Test func saysWhenMacOSDidNotDoIt() async throws {
        await #expect(throws: StartupProblem("macOS did not switch it (launchctl 1).")) { try await startup(status: 1).set(item("a"), false) }
        #expect(calls.all == ["disable gui/501/a"])
        await #expect(throws: StartupProblem("It won't start again, but it is still running until you sign out.")) { try await startup(bootout: 1).set(item("a"), false) }
        // Told to stop, and not done yet.
        try await startup(bootout: 36).set(item("a"), false)
    }

    /// Without the check: a job's file whose label is `../system/x` or `com.apple.Finder` switches something else.
    @Test(arguments: ["", "../system/com.vendor", "com.apple.Finder"])
    func aLabelThatNamesSomethingElseIsRefused(label: String) async throws {
        await #expect(throws: StartupProblem.self) { try await startup().set(item(label), false) }
        await #expect(throws: StartupProblem.self) { try await startup().set(item("com.vendor", control: .administrator), false) }
        #expect(calls.all.isEmpty)
    }

    /// Without it: "its program is gone" about a job that works, because a log it has yet to write is taken for the script.
    @Test(arguments: [
        ["/usr/bin/python3", "-m", "http.server", "--directory", "/nowhere/site"], ["/usr/bin/python3", "-m", "backup", "--log", "/nowhere/new.log"],
        ["/usr/bin/perl", "sync.pl", "/nowhere/out"], ["/usr/bin/env", "FOO=1", "rsync", "-a", "/nowhere/x"],
    ]) func anArgumentIsNoProgram(words: [String]) async throws {
        try job("Library/LaunchAgents/a.plist", ["Label": "com.vendor.a", "ProgramArguments": words])
        let item = try #require(await startup().items().first)
        #expect(!item.isMissing)
    }

    /// Without it: a job in the user's folder with the label of macOS' own ssh-agent switches that one off.
    @Test func aLabelOfMacOSWithoutApplesNameIsRefused() async throws {
        try tmp.file("System/Library/LaunchAgents/com.openssh.ssh-agent.plist")
        await #expect(throws: StartupProblem.self) { try await startup().set(item("com.openssh.ssh-agent"), false) }
        #expect(calls.all.isEmpty)
    }
}

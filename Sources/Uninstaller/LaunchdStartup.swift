import Foundation
import MacontrolCore

/// launchd's jobs that other software put on this Mac: `~/Library/LaunchAgents`, `/Library/LaunchAgents` and
/// `/Library/LaunchDaemons`. Apple's own are left out.
///
/// Off: launchd is told not to start the job again, and the job stops now. The job's file stays as it is, so on is always
/// possible. Apps set to open at login, and items registered through `SMAppService`,
/// are macOS's own list; no app may read it, so the screen points to System Settings for those.
public struct LaunchdStartup: Sendable {
    var home: URL
    var root: URL
    var runner: LaunchctlRunner
    var uid: uid_t

    public init(
        home: URL = FileManager.default.homeDirectoryForCurrentUser, root: URL = URL(fileURLWithPath: "/"),
        runner: LaunchctlRunner = .system, uid: uid_t = getuid()
    ) {
        self.home = home
        self.root = root
        self.runner = runner
        self.uid = uid
    }

    public var asSwitch: StartupSwitch { StartupSwitch(items: { await items() }, set: { try await set($0, $1) }) }

    public func items() async -> [StartupItem] {
        var user = Self.overrides(in: (try? await runner.output(["print-disabled", "gui/\(uid)"])) ?? "")
        // Nobody is signed in at the screen, as over SSH. The list is the same one.
        if user.isEmpty { user = Self.overrides(in: (try? await runner.output(["print-disabled", "user/\(uid)"])) ?? "") }
        let system = Self.overrides(in: (try? await runner.output(["print-disabled", "system"])) ?? "")
        let places: [(folder: URL, who: String, control: StartupItem.Control, overrides: [String: Bool])] = [
            (home.appendingPathComponent("Library/LaunchAgents"), "for you", .user, user),
            (root.appendingPathComponent("Library/LaunchAgents"), "for everyone", .user, user),
            (root.appendingPathComponent("Library/LaunchDaemons"), "for the whole Mac", .administrator, system),
        ]
        return await offCooperativePool {
            places.flatMap { place in
                FileSystem.children(of: place.folder).filter { $0.hasSuffix(".plist") }.sorted().compactMap {
                    item(at: place.folder.appendingPathComponent($0), who: place.who, control: place.control, overrides: place.overrides)
                }
            }
        }
    }

    private func item(at file: URL, who: String, control: StartupItem.Control, overrides: [String: Bool]) -> StartupItem? {
        if access(file.path, R_OK) != 0, errno == EACCES {
            // Named after its label, as they nearly always are.
            let label = file.deletingPathExtension().lastPathComponent
            if label.hasPrefix("com.apple.") && who != "for you" { return nil }
            return StartupItem(id: file.path, name: label, label: label, program: nil, when: "Its file can't be read, \(who)", isOn: overrides[label] ?? true, control: .administrator, file: file)
        }
        guard let job = LaunchdJob(plistAt: file), let plist = FileSystem.propertyList(at: file) else { return nil }
        // Apple's own jobs are not here, but software for everyone may be. In the user's folder, such a name is a disguise.
        guard !job.label.hasPrefix("com.apple.") || who == "for you" else { return nil }
        // Only a job of the user's own session can be switched as the user. One for the sign-in window runs elsewhere.
        let sessions = plist["LimitLoadToSessionType"].map { $0 as? [String] ?? [$0 as? String ?? ""] } ?? ["Aqua"]
        // An app is named by the program that starts, or by what `open` is told to open. Other arguments are only words.
        var program = job.paths.first
        // "zsh" says nothing; the script does, or the command after "-c". A command is no path, so nothing can be missing.
        var isCommand = false
        // "/usr/bin/env python3", or the program and its own name again.
        let interpreters = job.paths.prefix { Self.interpreters.contains(($0 as NSString).lastPathComponent) }
        if let interpreter = interpreters.last {
            let words = job.paths.dropFirst(interpreters.count)
            // What follows the script is the script's own. A shell's "-e" takes no command.
            let command = interpreter.hasSuffix("sh") ? /-[A-Za-z]*c/ : /-[A-Za-z]*[ce]/
            if let flag = words.prefix(while: { !$0.hasPrefix("/") }).firstIndex(where: { $0.wholeMatch(of: command) != nil }), flag + 1 < words.endIndex {
                (program, isCommand) = (String(words[flag + 1].prefix { !$0.isNewline }), true)
            } else if let index = words.indices.first(where: { index in
                !words[index].hasPrefix("-") && !(interpreter.hasSuffix("env") && words[index].contains("="))
                    && !(index > words.startIndex && Self.takeAValue.contains((interpreter as NSString).lastPathComponent + " " + words[index - 1]))
            }), case let script = words[index], script.hasPrefix("/") {
                // Only the first word that is no option: what comes later can be a file that is yet to be written.
                program = script
            }
        }
        let app = (program == "/usr/bin/open" ? job.paths : [program].compactMap { $0 }).lazy.compactMap(Self.app).first
        return StartupItem(
            id: file.path, name: app.map { $0.deletingPathExtension().lastPathComponent } ?? job.label, label: job.label, program: program,
            when: "\(Self.when(plist)), \(who)", isOn: overrides[job.label] ?? !(plist["Disabled"] as? Bool ?? false),
            // Only a full path says where the program should be.
            isMissing: !isCommand && program.map { $0.hasPrefix("/") && Self.isGone($0) } == true,
            control: sessions.contains("Aqua") ? control : .administrator, file: file
        )
    }

    public func set(_ item: StartupItem, _ isOn: Bool) async throws {
        // The label is text another program wrote: only one that names a job, and nothing of Apple's.
        // Not all of Apple's begin with its name: `com.openssh.ssh-agent`.
        guard !item.label.hasPrefix("com.apple."), item.label.contains("/") || access(root.path + "/System/Library/LaunchAgents/\(item.label).plist", F_OK) != 0 else {
            throw StartupProblem("It is named like a part of macOS, so macontrol does not switch it. Look at its file if you don't know it.")
        }
        guard item.control == .user, !item.label.isEmpty, !item.label.contains("/") else { throw StartupProblem("macontrol can't switch this one.") }
        let domain = "gui/\(uid)", service = domain + "/" + item.label
        let status = try await runner.run([isOn ? "enable" : "disable", service])
        guard status == 0 else { throw StartupProblem("macOS did not switch it (launchctl \(status)).") }
        if isOn {
            // Starts it now as well. It refuses a job that is loaded already, and one whose file it does not trust.
            if try await runner.run(["bootstrap", domain, item.id]) != 0, try await runner.run(["print", service]) != 0 {
                throw StartupProblem("It is on, but macOS did not start it now. If it is not there after you sign in again, something is wrong with its file.")
            }
        } else {
            do { try await Launchd.bootout(label: item.label, runner: runner, uid: uid) } catch UninstallError.bootoutFailed(_, Launchd.stillStopping) {
                // It was told to stop, and takes its time.
            } catch {
                throw StartupProblem("It won't start again, but it is still running until you sign out.")
            }
        }
    }

    /// `"label" => disabled`, or `=> true` on older versions, in what `launchctl print-disabled` prints. True is on.
    static func overrides(in text: String) -> [String: Bool] {
        Dictionary(text.matches(of: /"([^"\n]+)" => (disabled|enabled|true|false)/).map { (String($0.1), $0.2 == "enabled" || $0.2 == "false") }, uniquingKeysWith: { $1 })
    }

    private static let interpreters: Set = ["sh", "bash", "zsh", "env", "perl", "python", "python3", "ruby", "node"]

    /// Options whose value is the next word, which is not the script.
    private static let takeAValue: Set = [
        "sh -o", "bash -o", "bash -O", "bash --rcfile", "bash --init-file", "zsh -o", "env -u", "env -P", "env -C", "perl -I", "ruby -I", "ruby -r",
        "ruby -C", "python -W", "python -X", "python3 -W", "python3 -X", "node -r", "node --require", "node --import",
    ]

    /// Not merely unreadable: a program in someone else's closed folder may well be there, or on a disk that is not
    /// connected now.
    static func isGone(_ path: String) -> Bool {
        var info = stat()
        guard stat(path, &info) != 0, [ENOENT, ENOTDIR].contains(errno) else { return false }
        let parts = path.split(separator: "/")
        return parts.first != "Volumes" || parts.count < 3 || stat("/Volumes/" + parts[1], &info) == 0
    }

    /// The outermost app bundle that holds `path`.
    static func app(_ path: String) -> URL? {
        path.range(of: ".app/").map { URL(fileURLWithPath: String(path[..<$0.lowerBound]) + ".app") }
            ?? (path.hasSuffix(".app") ? URL(fileURLWithPath: path) : nil)
    }

    private static func when(_ plist: [String: Any]) -> String {
        if plist["RunAtLoad"] as? Bool == true || plist["KeepAlive"] as? Bool == true || plist["KeepAlive"] is [String: Any] { return "At startup" }
        if plist["StartInterval"] != nil || plist["StartCalendarInterval"] != nil { return "On a schedule" }
        return "When something asks for it"
    }
}

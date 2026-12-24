import Foundation
import MacontrolCore

/// launchd's jobs that other software put on this Mac: `~/Library/LaunchAgents`, `/Library/LaunchAgents` and
/// `/Library/LaunchDaemons`. Apple's own are left out.
///
/// Off means what System Settings means by it: launchd is told not to start the job again, and the job stops now. The job's
/// file stays as it is, so on is always possible. Apps set to open at login, and items registered through `SMAppService`,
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
        let user = Self.overrides(in: (try? await runner.output(["print-disabled", "gui/\(uid)"])) ?? "")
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
        guard let job = LaunchdJob(plistAt: file), let plist = FileSystem.propertyList(at: file) else { return nil }
        // Apple's own jobs are not here, but software for everyone may be. In the user's folder, such a name is a disguise.
        guard !job.label.hasPrefix("com.apple.") || who == "for you" else { return nil }
        // Only a job of the user's own session can be switched as the user. One for the sign-in window runs elsewhere.
        let sessions = plist["LimitLoadToSessionType"].map { $0 as? [String] ?? [$0 as? String ?? ""] } ?? ["Aqua"]
        // An app is named by the program that starts, or by what `open` is told to open. Other arguments are only words.
        let program = job.paths.first, app = (program == "/usr/bin/open" ? job.paths : [program].compactMap { $0 }).lazy.compactMap(Self.app).first
        return StartupItem(
            id: file.path, name: app.map { $0.deletingPathExtension().lastPathComponent } ?? job.label, label: job.label, program: program,
            when: "\(Self.when(plist)), \(who)", isOn: overrides[job.label] ?? !(plist["Disabled"] as? Bool ?? false),
            // Only a full path says where the program should be.
            isMissing: program.map { $0.hasPrefix("/") && Self.isGone($0) } ?? false,
            control: sessions.contains("Aqua") ? control : .administrator, file: file
        )
    }

    public func set(_ item: StartupItem, _ isOn: Bool) async throws {
        // The label is text another program wrote: only one that names a job, and nothing of Apple's.
        guard !item.label.hasPrefix("com.apple.") else {
            throw StartupProblem("It is named like a part of macOS, so macontrol does not switch it. Look at its file if you don't know it.")
        }
        guard item.control == .user, !item.label.isEmpty, !item.label.contains("/") else { throw StartupProblem("macontrol can't switch this one.") }
        let domain = "gui/\(uid)", service = domain + "/" + item.label
        let status = try await runner.run([isOn ? "enable" : "disable", service])
        guard status == 0 else { throw StartupProblem("macOS did not switch it (launchctl \(status)).") }
        if isOn {
            // Starts it now as well. It may refuse, for a job that is loaded already for one, and then it starts at the
            // next sign-in.
            _ = try? await runner.run(["bootstrap", domain, item.id])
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

    /// Not merely unreadable: a program in someone else's closed folder may well be there.
    private static func isGone(_ path: String) -> Bool {
        var info = stat()
        return stat(path, &info) != 0 && [ENOENT, ENOTDIR].contains(errno)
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

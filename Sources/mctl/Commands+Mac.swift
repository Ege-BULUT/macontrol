import AgentKit
import AppKit
import Foundation
import MacontrolCore
import Uninstaller

/// The commands about installed apps, and opening macontrol's own window.
extension Commands {
    static let canAskOnPhone = true
    static var startupSwitch: StartupSwitch { LaunchdStartup().asSwitch }

    private typealias Parameter = Command.Parameter
    private typealias Output = Command.Output

    var installedApps: [Command] { [apps, leftovers] }

    private var apps: Command {
        Command(name: "apps", summary: "Installed apps. To remove one, spotlight it: the user uninstalls it in the app.") { _ in
            let apps = try await uninstaller().installedApps().sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            return Output(json: .array(apps.map {
                .object(["name": .string($0.name), "path": .string($0.url.path), "id": $0.bundleIdentifier.map(JSON.string) ?? .null,
                         "version": $0.version.map(JSON.string) ?? .null, "kind": .string($0.kind.rawValue)])
            }), text: apps.map { "\($0.name)  \($0.version ?? "")  \($0.url.path)" }.joined(separator: "\n"))
        }
    }

    private var leftovers: Command {
        Command(name: "leftovers", summary: "What an app would leave behind, with the evidence for each item.", parameters: [
            Parameter(name: "app", help: "Its name, bundle id or path", isPositional: true, isRequired: true),
        ]) { arguments in
            let wanted = arguments["app"]?.string ?? ""
            let uninstaller = uninstaller()
            let matches = try await uninstaller.installedApps().filter {
                $0.name.caseInsensitiveCompare(wanted) == .orderedSame || $0.bundleIdentifier == wanted || $0.url.path == expand(wanted).path
            }
            guard let app = matches.first else { throw AgentError.usage("No installed app is called \"\(wanted)\". See mctl apps.") }
            let plan = try await uninstaller.plan(for: app)
            return Output(
                json: .object([
                    "app": .string(app.url.path), "bytes": .bytes(plan.appMeasurement.allocated), "blocker": plan.blocker.map(JSON.string) ?? .null,
                    "leftovers": .array(plan.leftovers.map {
                        .object(["path": .string($0.url.path), "bytes": .bytes($0.measurement.allocated), "evidence": .string($0.evidence.rawValue),
                                 "note": $0.note.map(JSON.string) ?? .null, "needsAdministrator": .bool($0.needsAdministrator)])
                    }),
                ]),
                text: table([(plan.appMeasurement.allocated, app.url.path)] + plan.leftovers.map { ($0.measurement.allocated, "\($0.url.path)  (\($0.evidence.rawValue)\($0.note.map { "; \($0)" } ?? ""))") })
                    + (plan.blocker.map { "\n\($0)" } ?? "")
            )
        }
    }

    /// The app this tool came with, else the installed one, if it knows `macontrol://` links.
    static func openInApp(_ session: AgentSession, inBackground: Bool) async throws {
        guard let app = Bundle.enclosingApp ?? NSWorkspace.shared.urlForApplication(toOpen: session.link) else {
            throw AgentError.usage("The macontrol app is not installed, or is too old to show plans. The user can run: mctl tui \(session.id)")
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = !inBackground
        configuration.addsToRecentItems = false
        _ = try await NSWorkspace.shared.open([session.link], withApplicationAt: app, configuration: configuration)
    }
}

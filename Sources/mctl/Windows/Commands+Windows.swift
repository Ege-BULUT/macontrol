import AgentKit
import Cleaner
import Foundation
import MacontrolCore
import WinSDK

extension Commands {
    /// What an app leaves behind is known for macOS app bundles only.
    var installedApps: [Command] { [] }

    /// macontrol does not run opencom on Windows yet.
    static let canAskOnPhone = false
    static var startupSwitch: StartupSwitch { RegistryStartup().asSwitch }

    static func openInApp(_ session: AgentSession, inBackground: Bool) async throws {
        throw AgentError.usage("On Windows macontrol has no window of its own. The user can run: mctl tui \(session.id)")
    }
}

/// What the console showed text as before, put back at the end.
private let codePage = GetConsoleOutputCP()

/// Everything mctl prints is UTF-8.
func prepareConsole() {
    guard codePage != 0, codePage != 65001 else { return }
    SetConsoleOutputCP(65001)
    atexit { SetConsoleOutputCP(codePage) }
}

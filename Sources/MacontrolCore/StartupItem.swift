import Foundation

/// Something this computer starts on its own, and whether macontrol can stop that.
public struct StartupItem: Sendable, Hashable, Identifiable {
    /// Who can switch it.
    public enum Control: Sendable, Hashable {
        /// macontrol, as this user.
        case user
        /// An administrator, in the system's own settings.
        case administrator
    }

    /// Where it is written down: the job's file, or the registry value.
    public let id: String
    /// The app it belongs to, else its own name.
    public var name: String
    /// What the system calls it: a launchd label, a registry value's name.
    public var label: String
    /// The program it starts, when that is known.
    public var program: String?
    /// "At sign-in, for this user", in words for the screen.
    public var when: String
    public var isOn: Bool
    /// The program is not there any more, so this does nothing.
    public var isMissing: Bool
    public var control: Control
    /// The file to show in the Finder, if it is one.
    public var file: URL?

    public init(
        id: String, name: String, label: String, program: String?, when: String, isOn: Bool, isMissing: Bool = false,
        control: Control, file: URL? = nil
    ) {
        self.id = id
        self.name = name
        self.label = label
        self.program = program
        self.when = when
        self.isOn = isOn
        self.isMissing = isMissing
        self.control = control
        self.file = file
    }
}

/// Lists what starts on its own, and switches one item. Uninstaller has the Mac's, Cleaner the one for Windows, and tests
/// their own.
public struct StartupSwitch: Sendable {
    public var items: @Sendable () async -> [StartupItem]
    /// Throws with words for the user when the system did not do it.
    public var set: @Sendable (_ item: StartupItem, _ isOn: Bool) async throws -> Void

    public init(items: @escaping @Sendable () async -> [StartupItem], set: @escaping @Sendable (_ item: StartupItem, _ isOn: Bool) async throws -> Void) {
        self.items = items
        self.set = set
    }
}

public struct StartupProblem: LocalizedError, Equatable {
    public var errorDescription: String?
    public init(_ words: String) { errorDescription = words }
}

extension StartupItem {
    /// What starts on its own and is not in the list.
    #if os(Windows)
    public static let systemsOwn = "Windows starts some apps from other places: Store apps, scheduled tasks and services. Task Manager, Task Scheduler and Services show those."
    #else
    public static let systemsOwn = "Apps set to open at login are on macOS's own list, which no other app may read. System Settings shows them, under Login Items & Extensions."
    #endif
}

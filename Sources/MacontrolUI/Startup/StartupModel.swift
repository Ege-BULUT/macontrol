import Foundation
import MacontrolCore
import Observation

/// What starts on its own, and a switch for each. Nothing is removed, so every switch goes both ways.
@Observable
public final class StartupModel {
    private(set) var items: [StartupItem]
    private(set) var isLoading = false
    private(set) var hasLoaded: Bool
    /// Items being switched.
    private(set) var switching: Set<StartupItem.ID> = []
    private(set) var problems: [StartupItem.ID: String] = [:]

    private let system: StartupSwitch?

    /// No switch: sample items, and nothing real is changed.
    public init(system: StartupSwitch?, items: [StartupItem] = []) {
        self.system = system
        self.items = items
        hasLoaded = !items.isEmpty
    }

    func reload() async {
        guard let system, !isLoading else { return }
        isLoading = true
        let found = await system.items()
        (items, isLoading, hasLoaded, problems) = (found, false, true, [:])
    }

    func set(_ item: StartupItem, _ isOn: Bool) async {
        guard item.control == .user, item.isOn != isOn, switching.insert(item.id).inserted else { return }
        defer { switching.remove(item.id) }
        problems[item.id] = nil
        guard let system else {
            if let index = items.firstIndex(of: item) { items[index].isOn = isOn }
            return
        }
        do { try await system.set(item, isOn) } catch { problems[item.id] = error.localizedDescription }
        // What the system says now, not what was asked for.
        items = await system.items()
        if problems[item.id] == nil, let now = items.first(where: { $0.id == item.id }), now.isOn != isOn {
            problems[item.id] = "\(Here.system) did not switch it."
        }
    }

    /// The space bar on highlighted items.
    func toggle(_ ids: Set<StartupItem.ID>) async {
        for item in items where ids.contains(item.id) { await set(item, !item.isOn) }
    }

    /// The ones macontrol can switch, then the ones for an administrator.
    var groups: [(control: StartupItem.Control, title: String, items: [StartupItem])] {
        [(.user, "You can switch these"), (.administrator, "An administrator can switch these")].compactMap { control, title in
            let items = items.filter { $0.control == control }.sorted { ($0.isMissing ? 0 : 1, $0.name.lowercased(), $0.id) < ($1.isMissing ? 0 : 1, $1.name.lowercased(), $1.id) }
            return items.isEmpty ? nil : (control, title, items)
        }
    }

    var headline: String {
        let on = items.count(where: \.isOn)
        if items.isEmpty { return hasLoaded ? "Nothing starts on its own" : "Looking for startup items…" }
        return on == 0 ? "Everything here is off" : on == 1 ? "1 program starts on its own" : "\(on) programs start on their own"
    }

    #if os(Windows)
    var subheadline: String { "Off means what it means in Task Manager. The program stays installed, and you can turn it on again." }
    static let systemsOwn = "Windows starts some apps from other places: Store apps, scheduled tasks and services. Task Manager, Task Scheduler and Services show those."
    #else
    var subheadline: String { "Off stops it now and keeps it from starting again. The app stays installed, and you can turn it on again." }
    static let systemsOwn = "Apps set to open at login are on macOS's own list, which no other app may read. System Settings shows them, and the ones that need an administrator."
    #endif

    /// The program, or what the system calls the item. A name without a folder is found on the system's own path.
    static func program(of item: StartupItem) -> String {
        item.program.map { Here.isAbsolute($0) ? URL(fileURLWithPath: $0).displayPath : $0 } ?? item.label
    }

    static let missing = "Its program is not there any more, so it does nothing. You can turn it off."
}

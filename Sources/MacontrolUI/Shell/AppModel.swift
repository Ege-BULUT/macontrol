import AgentKit
import Cleaner
import Foundation
import MacontrolCore
import Observation
import Safety
import ScanEngine
#if os(macOS)
import Uninstaller
#endif

/// App-wide state: services, navigation and one model per screen.
@Observable
public final class AppModel {
    public var selection: SidebarItem
    public var volume: VolumeSummary?
    /// When `volume` was read. Purgeable space is a moving promise, so it is shown with its date.
    public private(set) var volumeReadAt: Date?
    public private(set) var scope: ScanScope?
    public private(set) var isScanning = false
    /// Drives the "Choose Folder" panel, which both the toolbar and ⌘O open.
    public var isChoosingFolder = false

    public let access: AccessModel
    public let diskMap: DiskMapModel
    public let clean: CleanModel
    public let duplicates: DuplicatesModel
    public let startup: StartupModel
    public let memory: MemoryModel
    public let history: HistoryModel
    public let agent: AgentModel
    public let updates: UpdateModel
    #if os(macOS)
    public let uninstall: UninstallModel
    public let debloat: DebloatModel
    #endif
    /// Session-wide hardcore switch, off at every launch.
    public let hardcore: HardcoreMode
    /// Starts the administrator helper; nil without the app bundle. Never handed to Disk Map (DESIGN-debloat D8).
    public let administrator: PrivilegedLauncher?

    private var scanTask: Task<Void, Never>?

    public var fullDiskAccess: FullDiskAccess { access.status }

    #if os(macOS)
    public init(
        selection: SidebarItem = .overview,
        fullDiskAccess: FullDiskAccess,
        volume: VolumeSummary?,
        diskMap: DiskMapModel,
        clean: CleanModel,
        uninstall: UninstallModel,
        history: HistoryModel,
        access: AccessModel? = nil,
        volumeReadAt: Date? = nil,
        hardcore: HardcoreMode = HardcoreMode(),
        debloat: DebloatModel = .demo(),
        administrator: PrivilegedLauncher? = nil,
        agent: AgentModel = .demo(),
        duplicates: DuplicatesModel = .demo(),
        startup: StartupModel = .demo(),
        memory: MemoryModel = .demo(),
        updates: UpdateModel = .none()
    ) {
        self.selection = selection
        self.access = access ?? AccessModel(status: fullDiskAccess, probe: { fullDiskAccess }, openURL: { _ in false })
        self.volume = volume
        self.volumeReadAt = volumeReadAt ?? (volume == nil ? nil : Date())
        self.diskMap = diskMap
        self.clean = clean
        self.uninstall = uninstall
        self.history = history
        self.hardcore = hardcore
        self.debloat = debloat
        self.administrator = administrator
        self.agent = agent
        self.duplicates = duplicates
        self.startup = startup
        self.memory = memory
        self.updates = updates
        // One switch for every screen: a confirmation reads the mode from here when it opens.
        clean.hardcore = hardcore
        uninstall.hardcore = hardcore
        diskMap.hardcore = hardcore
        duplicates.hardcore = hardcore
        agent.onMoved = { [diskMap] in diskMap.takeOff($0) }
        duplicates.onMoved = { [diskMap] in diskMap.takeOff($0) }
    }
    #else
    /// `mctl tui`, the only interface on Windows.
    init(service: AgentService) {
        selection = .overview
        access = AccessModel(status: .probe())
        volume = try? VolumeSummary.of(Here.root)
        volumeReadAt = Date()
        diskMap = DiskMapModel(engine: service.engine, trash: service.trash)
        clean = CleanModel(cleaner: service.cleaner, trash: service.trash)
        duplicates = DuplicatesModel(engine: service.engine, trash: service.trash)
        startup = StartupModel(system: RegistryStartup().asSwitch)
        memory = MemoryModel(source: .system)
        history = HistoryModel(trash: service.trash)
        hardcore = HardcoreMode()
        administrator = nil
        agent = AgentModel(service: service)
        updates = .live()
        agent.onMoved = { [diskMap] in diskMap.takeOff($0) }
        duplicates.onMoved = { [diskMap] in diskMap.takeOff($0) }
    }

    static func terminal(service: AgentService) -> AppModel { AppModel(service: service) }
    #endif

    /// Files are on the move, so a restart would leave that half done. The other screens move theirs under a sheet, and
    /// nothing in the window can be pressed meanwhile.
    var isWorking: Bool { agent.isWorking || !history.undoing.isEmpty }

    // MARK: Agents

    /// A `macontrol://session/<id>` link from `mctl show`. Any page can open one too, so all it does is show a plan that
    /// is already on this Mac.
    public func open(_ link: URL) {
        guard let id = AgentSession.id(fromLink: link) else { return }
        openSession(id)
    }

    /// Shows a plan, or the place a spotlight points at. False when there is no such session.
    @discardableResult
    public func openSession(_ id: String) -> Bool {
        guard agent.open(id), let session = agent.current else { return false }
        if session.items.isEmpty, let spotlight = session.spotlight {
            locate(URL(fileURLWithPath: spotlight.path), "\(session.agent): \(spotlight.note)")
        } else {
            selection = .agent
        }
        return true
    }

    /// Puts a spotlight on `url`: an app in Uninstall, anything else on the Disk Map, scanning its folder first if the
    /// map does not hold it.
    func locate(_ url: URL, _ note: String) {
        #if os(macOS)
        if url.pathExtension == "app" {
            uninstall.query = ""
            uninstall.filter = .all
            uninstall.selectedApp = url
            uninstall.agentNote = (url, note)
            selection = .uninstall
            return
        }
        #endif
        selection = .diskMap
        if diskMap.putSpotlight(on: url, note: note) { return }
        let home = ScanScope.home.url
        let scope: ScanScope = url.path.hasPrefix(home.path + "/") ? .home : .folder(url.deletingLastPathComponent())
        diskMap.pendingSpotlight = (url, note)
        scan(scope)
    }

    /// Starts a Disk Map scan of `scope`, replacing any scan in flight.
    public func scan(_ scope: ScanScope) {
        self.scope = scope
        scanTask?.cancel()
        isScanning = true
        scanTask = Task {
            await diskMap.scan(scope.url)
            guard !Task.isCancelled else { return }
            isScanning = false
            refreshVolume()
        }
    }

    /// ⌘R: again, what the screen shows.
    public func rescan() {
        switch selection {
        case .duplicates: if !duplicates.isScanning { duplicates.scan() }
        case .startup: Task { await startup.reload() }
        case .memory: Task { await memory.refresh() }
        default: scan(scope ?? .home)
        }
    }

    /// ⌘O.
    func choose(_ folder: URL) {
        guard selection != .duplicates else { return duplicates.scan(.folder(folder)) }
        // These show nothing of a scan, and no button that stops it.
        if [.startup, .memory].contains(selection) { selection = .diskMap }
        scan(.folder(folder))
    }

    public func stopScan() {
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
    }

    func refreshVolume() {
        guard let fresh = try? VolumeSummary.of(Here.root) else { return }
        volume = fresh
        volumeReadAt = Date()
    }

    #if os(macOS)
    /// The real app, wired to the real services.
    public static func live() -> AppModel {
        let engine = ScanEngine()
        let trash = TrashService()
        let catalog = (try? CleanupCatalog.bundled()) ?? CleanupCatalog(version: 0, rules: [])
        let hardcore = HardcoreMode()
        let administrator = PrivilegedLauncher.bundled()
        let uninstaller = Uninstaller(engine: engine, trash: trash, administrator: administrator)
        Task { await trash.recoverPrivilegedResults() }
        // Probing at launch also gets the app listed in the Full Disk Access pane (P8).
        let access = AccessModel(status: .probe())
        access.isOnboardingPresented = access.isLimited
        return AppModel(
            fullDiskAccess: access.status,
            volume: try? VolumeSummary.of(Here.root),
            // No launcher for Disk Map: root-owned items there stay "Needs admin" (DESIGN-debloat D8, r2: sec 3a).
            diskMap: DiskMapModel(engine: engine, trash: trash),
            clean: CleanModel(cleaner: Cleaner(catalog: catalog, engine: engine), trash: trash, administrator: administrator),
            uninstall: UninstallModel(uninstaller: uninstaller),
            history: HistoryModel(trash: trash),
            access: access,
            hardcore: hardcore,
            debloat: DebloatModel(uninstaller: uninstaller, hardcore: hardcore),
            administrator: administrator,
            agent: AgentModel(service: AgentService(cleaner: Cleaner(catalog: catalog, engine: engine), engine: engine, trash: trash)),
            duplicates: DuplicatesModel(engine: engine, trash: trash),
            startup: StartupModel(system: LaunchdStartup().asSwitch),
            memory: MemoryModel(source: .system),
            updates: .live()
        )
    }

    /// The same services for `mctl tui`. No administrator helper, and nothing there turns hardcore mode on: a program
    /// that types into a terminal must not reach either.
    static func terminal(service: AgentService) -> AppModel {
        let uninstaller = Uninstaller(engine: service.engine, trash: service.trash)
        let hardcore = HardcoreMode()
        return AppModel(
            fullDiskAccess: .probe(), volume: try? VolumeSummary.of(Here.root),
            diskMap: DiskMapModel(engine: service.engine, trash: service.trash), clean: CleanModel(cleaner: service.cleaner, trash: service.trash),
            uninstall: UninstallModel(uninstaller: uninstaller), history: HistoryModel(trash: service.trash), hardcore: hardcore,
            debloat: DebloatModel(uninstaller: uninstaller, hardcore: hardcore), agent: AgentModel(service: service),
            duplicates: DuplicatesModel(engine: service.engine, trash: service.trash), startup: StartupModel(system: LaunchdStartup().asSwitch), memory: MemoryModel(source: .system)
        )
    }

    /// The whole app on sample data, for `Macontrol --demo`: everything can be pressed and nothing real is touched,
    /// because no model here has a service.
    public static func sandbox() -> AppModel {
        let model = demo(selection: .diskMap, pretends: true)
        model.diskMap.style = .cosmos
        return model
    }

    /// Fixed sample data for snapshots and previews. Touches no real files.
    public static func demo(selection: SidebarItem = .overview, fullDiskAccess: FullDiskAccess = .granted, updates: UpdateModel = .none(), pretends: Bool = false) -> AppModel {
        var support = RemovalSupport.demo
        support.pretends = pretends
        let hardcore = HardcoreMode()
        let model = AppModel(
            selection: selection,
            fullDiskAccess: fullDiskAccess,
            volume: VolumeSummary(
                name: "Macintosh HD", capacity: 494_384_795_648,
                available: 131_207_000_000, availableForImportantUsage: 139_415_000_000
            ),
            diskMap: .demo(),
            clean: .demo(),
            uninstall: .demo(),
            history: .demo(),
            volumeReadAt: Date(timeIntervalSince1970: 1_790_000_000),
            hardcore: hardcore,
            debloat: .demo(hardcore: hardcore, support: support),
            updates: updates
        )
        model.scope = .home
        model.diskMap.support = support
        model.clean.support = support
        model.duplicates.support = support
        model.uninstall.support = support
        return model
    }
    #endif
}

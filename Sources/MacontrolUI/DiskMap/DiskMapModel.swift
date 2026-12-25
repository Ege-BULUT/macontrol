import Foundation
import MacontrolCore
import Observation
import Safety
import ScanEngine

/// State of the Disk Map: the scanned tree, where the map is focused, what is selected and staged.
///
/// Navigation never touches the disk: drill-down, back and up read the tree in memory (F-0013), and
/// a Move to Trash splices the tree in place instead of rescanning (F-0052).
@Observable
public final class DiskMapModel {
    public internal(set) var tree: ScanTree?
    public private(set) var progress: ScanProgress?
    public private(set) var isScanning = false
    public private(set) var scanError: String?
    /// The folder the map is drilled into. Only a folder the map can open is accepted: the Overview sets
    /// this directly, and a stale index must not put the map inside a file, a package or the Trash.
    public var focus: Int {
        get { focusNode }
        set {
            guard newValue != focusNode, canFocus(newValue) else { return }
            focusNode = newValue
            showsAllSmallerItems = false
            listLimit = Self.listPage
        }
    }
    private var focusNode = ScanTree.root
    /// Bumped whenever `tree` changes, so layouts of an older tree are never reused.
    private(set) var treeVersion = 0

    var selection: MapItem?
    var style: MapStyle = .sunburst
    /// The side list shows every member of the focus's "smaller items" row instead of one summary row.
    var showsAllSmallerItems = false
    /// Node rows the side list shows before folding the rest into one "more items" row.
    var listLimit = DiskMapModel.listPage
    static let listPage = 500
    var quickLookURL: URL?
    /// Why the last "Add to Discard Pile" was refused, shown until the selection changes.
    var stagingMessage: String?

    /// Where an agent (or the plan on the Agent screen) points, until the user closes it or a new scan loses it.
    var spotlight: MapSpotlight?
    /// Waits for the scan that will hold it.
    @ObservationIgnored var pendingSpotlight: (url: URL, note: String)?

    var backStack: [Int] = []
    var forwardStack: [Int] = []

    var pile = DiscardPile()
    var review: ReviewState? {
        // The map stood behind the sheet. Now it can show what went.
        didSet { if review == nil, fall?.isHeld == true { startFall() } }
    }
    /// Items this session moved to the Trash. Their bytes are "In Trash", never "freed" (F-0042).
    var trashed: [TrashedItem] = []
    /// The app's one switch; `AppModel` hands every screen the same instance. There is no administrator launcher
    /// here: Disk Map keeps "Needs admin" and Reveal in Finder for root-owned items (DESIGN-debloat D8, r2: sec 3a).
    var hardcore = HardcoreMode()
    var support = RemovalSupport()

    /// The layout on screen. It stays until its replacement is ready, so the map never flashes empty.
    private(set) var layout: MapLayout?
    private var layoutCache: [LayoutKey: MapLayout] = [:]
    private var cacheOrder: [LayoutKey] = []
    /// The camera's way to the folder just opened or left. The view shows it instead of `layout` while it lasts.
    private(set) var flight: MapFlight?
    /// What just went to the Trash, on its way out of the Cosmos view.
    private(set) var fall: CosmosFall?
    // The side list asks for its rows on every selection change; sorting a flat folder of 200k
    // names took 244 ms there, so the sort and the rows are kept until what they depend on changes.
    @ObservationIgnored var sortedCache: (version: Int, node: Int, children: [Int])?
    @ObservationIgnored var rowsCache: (key: ListRowsKey, rows: [ListRow])?

    let scanEngine: ScanEngine?
    let trashService: TrashService?
    private var scanTask: Task<Void, Never>?
    /// Only the newest scan may write: a cancelled scan's stream can still deliver buffered events.
    private var scanGeneration = 0

    public init(engine: ScanEngine?, trash: TrashService?, tree: ScanTree? = nil) {
        self.scanEngine = engine
        self.trashService = trash
        self.tree = tree
    }

    // MARK: Scanning

    /// Scans `root` and shows it once complete. Until then, and after a Stop, the previous map stays.
    /// Cancelling the caller, or `cancelScan()`, stops the walk.
    func scan(_ root: URL) async {
        guard let engine = scanEngine else { return }
        scanTask?.cancel()
        let generation = beginScan()
        let task = Task {
            do {
                for try await event in engine.scan(root) {
                    if Task.isCancelled { break }
                    receive(event, generation: generation)
                }
            } catch {
                if !Task.isCancelled, generation == scanGeneration {
                    scanError = "Could not scan “\(root.lastPathComponent)”: \(error.localizedDescription)"
                }
            }
            finishScan(generation)
        }
        scanTask = task
        await withTaskCancellationHandler { await task.value } onCancel: { task.cancel() }
    }

    func cancelScan() {
        scanTask?.cancel()
    }

    /// Makes a new scan the only one allowed to change what is shown.
    func beginScan() -> Int {
        scanGeneration += 1
        scanError = nil
        progress = nil
        isScanning = true
        return scanGeneration
    }

    func receive(_ event: ScanEvent, generation: Int) {
        guard generation == scanGeneration else { return }
        switch event {
        case .progress(let update): progress = update
        case .completed(let result): replaceTree(result)
        }
    }

    func finishScan(_ generation: Int) {
        guard generation == scanGeneration else { return }
        isScanning = false
        progress = nil
    }

    /// Shows a new scan. Staged items found again at the same path, as the same file, stay staged.
    /// The In Trash list described the old map; those moves stay in History.
    private func replaceTree(_ newTree: ScanTree) {
        let staged = pile.items
        tree = newTree
        treeDidChange()
        focusNode = ScanTree.root
        showsAllSmallerItems = false
        listLimit = Self.listPage
        selection = nil
        backStack = []
        forwardStack = []
        trashed = []
        layout = nil
        flight = nil
        fall = nil
        let pointed = pendingSpotlight ?? spotlight.map { ($0.url, $0.note) }
        pendingSpotlight = nil
        spotlight = nil
        if let pointed { _ = putSpotlight(on: pointed.0, note: pointed.1) }
        pile.removeAll()
        for item in staged {
            guard let node = newTree.node(at: item.url), newTree.identity(of: node) == item.identity else { continue }
            _ = pile.add(node, in: newTree)
        }
    }

    /// Call after `tree` changed in place: layouts of the old tree are dropped, the on-screen one
    /// stays until its replacement is ready.
    func treeDidChange() {
        treeVersion += 1
        layoutCache = [:]
        cacheOrder = []
    }

    // MARK: Navigation

    var canGoBack: Bool { !backStack.isEmpty }
    var canGoForward: Bool { !forwardStack.isEmpty }
    var canGoUp: Bool { tree?.parent(of: focus) != nil }

    /// The scan root, or a live folder the map draws into (not a package, a mount point or a file).
    func canFocus(_ node: Int) -> Bool {
        if node == ScanTree.root { return true }
        guard let tree, (0..<tree.count).contains(node) else { return false }
        return tree.isExpandable(node) && !tree.isRemoved(node)
    }

    func drill(into node: Int) {
        guard node != focus, canFocus(node) else { return }
        backStack.append(focus)
        forwardStack = []
        focus = node
        selection = nil
    }

    /// Goes to the enclosing folder and selects the folder just left.
    func goUp() {
        guard let parent = tree?.parent(of: focus) else { return }
        let left = focus
        drill(into: parent)
        selection = .node(left)
    }

    func goBack() {
        guard let previous = backStack.popLast() else { return }
        forwardStack.append(focus)
        focus = previous
        selection = nil
    }

    func goForward() {
        guard let next = forwardStack.popLast() else { return }
        backStack.append(focus)
        focus = next
        selection = nil
    }

    /// Double-click or Return: a folder opens, "smaller items" opens in the list.
    func open(_ item: MapItem) {
        switch item {
        case .node(let node):
            drill(into: node)
        case .smallerItems(let parent, _):
            drill(into: parent)
            showsAllSmallerItems = true
            selection = item
        }
    }

    /// Selects `item` and makes sure the side list shows it.
    func select(_ item: MapItem?) {
        selection = item
        stagingMessage = nil
        guard case .node(let node) = item, tree?.parent(of: node) == focus else { return }
        if focusSmallerItems.contains(node) { showsAllSmallerItems = true }
        if let index = sortedChildren(of: focus).firstIndex(of: node), index >= listLimit {
            listLimit = (index / Self.listPage + 1) * Self.listPage
        }
    }

    /// Arrow keys: the previous or next sibling, in size order.
    func moveSelection(by offset: Int) {
        guard let tree else { return }
        let current: Int? = switch selection {
        case .node(let node): node
        case .smallerItems(_, let members): members.first
        case nil: nil
        }
        let parent = current.flatMap(tree.parent(of:)) ?? focus
        let siblings = sortedChildren(of: parent)
        guard !siblings.isEmpty else { return }
        guard let current, let index = siblings.firstIndex(of: current) else {
            select(.node(siblings[0]))
            return
        }
        select(.node(siblings[min(max(index + offset, 0), siblings.count - 1)]))
    }

    /// A click in the sunburst's centre goes up one level; the second click of a double-click is not another step.
    func centerClicked(clickCount: Int) {
        if clickCount <= 1 { goUp() }
    }

    var selectedNode: Int? {
        if case .node(let node) = selection { node } else { nil }
    }

    func url(of node: Int) -> URL? {
        tree?.url(of: node)
    }

    // MARK: Layout

    func layoutKey(width: Double, height: Double, scale: Double, pixel: Int = 2) -> LayoutKey {
        LayoutKey(treeVersion: treeVersion, focus: focus, style: style, width: Int(width), height: Int(height), scale: scale, pixel: pixel)
    }

    /// Shows the layout for `key`, from the cache or computed off the main actor. `isAnimated` flies there from the
    /// folder on screen. Called from `.task(id:)`, so a newer request cancels this one.
    func prepareLayout(_ key: LayoutKey, isAnimated: Bool = false) async {
        guard let result = await makeLayout(key) else { return }
        let old = layout
        var next: MapFlight?
        if isAnimated, let tree, let old, old.key.focus != key.focus, old.key.isSameView(as: key) {
            func trip() -> MapTrip {
                MapTrip(from: flight?.trip.position(at: MapClock.now) ?? .at(old.key.focus), to: key.focus, in: tree, start: MapClock.now)
            }
            var layouts = (flight?.layouts ?? [:]).merging([old.key.focus: old, key.focus: result]) { $1 }
            for folder in trip().folders where layouts[folder]?.key.isSameView(as: key) != true {
                var stop = key
                stop.focus = folder
                layouts[folder] = await makeLayout(stop)
            }
            guard !Task.isCancelled, key.treeVersion == treeVersion else { return }
            // Drawing the stops took a moment, so the trip starts over from where the camera is now.
            next = MapFlight(trip: trip(), layouts: layouts)
        }
        if isAnimated, let tree, let old, old.key.focus == key.focus, old.key.treeVersion != key.treeVersion {
            fall = CosmosFall(before: old, after: result, in: tree, start: .infinity)
            // Making it takes a moment, which is not part of the act.
            if review == nil { fall?.start = MapClock.now }
        } else if old?.key != key {
            fall = nil
        }
        flight = next
        layout = result
        endFallInTime()
        guard let ends = next.map({ $0.trip.start + $0.trip.duration }) else { return }
        Task {
            try? await Task.sleep(for: .seconds(max(0, ends - MapClock.now)))
            if flight?.trip.start == next?.trip.start { flight = nil }
        }
    }

    /// The sheet is gone in a moment; then the act begins.
    private func startFall() {
        fall?.start = MapClock.now + 0.3
        endFallInTime()
    }

    private func endFallInTime() {
        guard let end = fall?.end, end.isFinite else { return }
        Task {
            try? await Task.sleep(for: .seconds(max(0, end - MapClock.now)))
            if fall?.end == end { fall = nil }
        }
    }

    var isFalling: Bool { fall.map { !$0.isHeld && MapClock.now < $0.end } ?? false }

    /// A click or a key ends the act, for people who have more to do.
    ///
    /// True when there was one: then the click or key has done its work.
    @discardableResult func skipFall() -> Bool {
        guard isFalling else { return false }
        fall = nil
        return true
    }

    /// Nothing else can be clicked on the way.
    var isMoving: Bool { flight?.frame(at: MapClock.now) != nil || isFalling }

    private func makeLayout(_ key: LayoutKey) async -> MapLayout? {
        if let cached = layoutCache[key] { return cached }
        guard let tree, key.treeVersion == treeVersion else { return nil }
        guard let result = try? await MapLayoutBuilder.layout(of: tree, for: key), result.key.treeVersion == treeVersion else { return nil }
        if layoutCache[key] == nil { cacheOrder.append(key) }
        layoutCache[key] = result
        if cacheOrder.count > 24 { layoutCache[cacheOrder.removeFirst()] = nil }
        return result
    }

    /// The top-level "smaller items" of the focus in the current layout, if any.
    var focusSmallerItems: [Int] {
        guard let layout, layout.key.focus == focus, layout.key.treeVersion == treeVersion else { return [] }
        for index in layout.topLevel {
            if case .smallerItems(_, let members) = layout.elements[index].item { return members }
        }
        return []
    }
}

/// Something this session moved to the Trash.
struct TrashedItem: Identifiable, Hashable, Sendable {
    let node: Int
    let parent: Int
    let name: String
    let bytes: UInt64

    var id: Int { node }
}

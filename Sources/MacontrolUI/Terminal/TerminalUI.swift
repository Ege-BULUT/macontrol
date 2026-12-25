import AgentKit
import Cleaner
import Foundation
import MacontrolCore
import ScanEngine

/// One line of a list. The cursor stops on lines with an `id`.
struct TerminalRow {
    enum Mark { case none, on, off, unavailable, trash }

    var id: String?
    var mark = Mark.none
    /// Dimmed, before `text`, in a column of its own.
    var label: String?
    var text: String
    var style = TerminalStyle.plain
    /// Dimmed, after `text`.
    var detail = ""
    var tag: SafetyLevel?
    var trailing = ""
    var trailingStyle = TerminalStyle.plain
    var indent = 0
    /// A dot before the text, in the item's colour on the map.
    var color: UInt32?
    /// A line under the text, as long as this share of the row.
    var share: Double?
    /// Rows with the same group are one card.
    var group: String?
    /// One click opens it; the others are chosen first and open with the second click.
    var opensOnClick = false
    /// A small button at the right end.
    var button: (words: String, press: () -> Void)?
    /// What Finder shows for this line.
    var url: URL?
    var space: (() -> Void)?
    var enter: (() -> Void)?

    static func note(_ text: String, indent: Int = 4, style: TerminalStyle = .dim, width: Int) -> [TerminalRow] {
        TerminalCanvas.wrap(text, to: max(width - indent, 8)).map { TerminalRow(text: $0, style: style, indent: indent) }
    }

    static func header(_ text: String, trailing: String = "") -> TerminalRow {
        TerminalRow(text: text, style: .bold, trailing: trailing, trailingStyle: .dim)
    }

    static let blank = TerminalRow(text: "")
}

/// The question before anything moves, then what happened. The same facts as the app's sheets.
struct TerminalDialog {
    /// An extra key the dialog answers to, with its words.
    struct Option {
        var key: Character
        var words: String
        var press: () -> Void
    }

    var title: String
    var lines: [String] = []
    var warning: String?
    var rows: [TerminalRow]
    /// The word beside `y`; nil when there is nothing left to confirm.
    var confirm: String?
    /// False until the option is ticked. The button is there before that, so that it does not appear under the pointer.
    var canConfirm = true
    var isWorking = false
    var stage: String { title + (isWorking ? "…" : "") }
    var option: Option?
    /// For work that can take long.
    var onStop: (() -> Void)?
    var onConfirm: () -> Void = {}
    var onClose: () -> Void
}

/// Something the pointer can use. The last one drawn is on top.
struct TerminalTarget {
    var area: TerminalArea
    var id: String
    var click: ((TerminalMouse) -> Void)?
    var secondClick: ((TerminalMouse) -> Void)?
    /// -1 up, 1 down.
    var wheel: ((TerminalMouse, Int) -> Void)?
}

/// The app's screens as text: same models, same order, same words. Draws into a canvas and answers to keys and
/// the pointer.
final class TerminalUI {
    typealias Area = TerminalArea
    static let minimumSize = (columns: 72, rows: 18)

    let model: AppModel
    private(set) var isDone = false
    /// The line the cursor is on, by screen and pane, so a list that changes under it does not move it to another item.
    var cursors: [String: String] = [:]
    /// Uninstall's right side, Debloat has none.
    var isInDetail = false
    var isFiltering = false
    /// Duplicates: the folder being typed, and whether Return found none there.
    var folder = "", isFolderMissing = false
    var showsHelp = false
    var showsUpdates = false
    /// The Agent plan the user is asked about, as it was when the question opened.
    var approving: AgentSession?
    private var dialogOffset = 0
    /// The dialog's question as it was drawn last, and since when. Work and its result are other ones in the same place.
    private var dialogShown: (stage: String, time: Double)?
    private var isTooSmall = false
    /// The last frame's lines, which keys act on: what the user saw.
    var lists: [String: [TerminalRow]] = [:]
    /// The first line shown of each list, and the cursor it was scrolled to.
    private var scrolls: [String: (offset: Int, cursor: String?)] = [:]
    private var pageSize = 10
    /// The last frame's targets, and the pointer.
    private(set) var targets: [TerminalTarget] = []
    private(set) var pointer: (x: Int, y: Int)?
    private var hovered: String?
    private var lastWheel = 0.0
    private var mapSize = (columns: 0, rows: 0)
    private var seenMapSelection: MapItem?
    private var seenMapFocus = -1
    private var lastTick = -1.0
    private var visited: SidebarItem?
    private var estimate: (key: CleanModel.EstimateKey, task: Task<Void, Never>)?
    private var copiesEstimate: (key: DuplicatesModel.EstimateKey, task: Task<Void, Never>)?
    /// Duplicates' lines, which are many and change only with these.
    var copyRows: (groups: [DuplicateGroup], selection: Set<URL>, rows: [TerminalRow]) = ([], [], [])
    private var memoryRead = -Double.infinity
    /// Where the cursor was in Memory's list, for when its app ends.
    var memoryPlace = 0
    var planTask: (app: URL?, task: Task<Void, Never>)?
    private let reducesMotion: Bool

    init(model: AppModel, reducesMotion: Bool = true) {
        self.model = model
        self.reducesMotion = reducesMotion
    }

    /// The list the arrow keys move in.
    var pane: String { model.selection == .uninstall && isInDetail ? "uninstall-detail" : model.selection.rawValue }
    /// Something moves on screen, so the next frame can't wait.
    var isMoving: Bool { model.selection == .diskMap && model.diskMap.isMoving }

    // MARK: Background work

    /// Called before every frame. Four times a second it starts what the current screen needs and follows the agent's sessions.
    func tick() {
        if visited != model.selection {
            visited = model.selection
            visit(model.selection)
        }
        let now = MapClock.now
        if now - lastTick > 0.25 {
            if Int(now) != Int(lastTick) { model.agent.reload() }
            lastTick = now
            // The key is nil while files are read: what comes after has the same key, and not the same estimate.
            if model.selection == .clean, model.clean.estimateKey != estimate?.key {
                estimate?.task.cancel()
                estimate = model.clean.estimateKey.map { ($0, Task { await model.clean.refreshEstimate() }) }
            }
            if model.selection == .duplicates, model.duplicates.estimateKey != copiesEstimate?.key {
                copiesEstimate?.task.cancel()
                copiesEstimate = model.duplicates.estimateKey.map { ($0, Task { await model.duplicates.refreshEstimate() }) }
            }
            if model.selection == .memory, now - memoryRead > 3 {
                memoryRead = now
                Task { await model.memory.refresh() }
            }
            if model.selection == .uninstall { loadPlanIfNeeded() }
        }
    }

    /// What the map should show, in the space the last frame gave it. A cell is 8 by 16 points, so a folder's 16-point
    /// header is one line. The scale merges tiles under about five cells.
    private var mapKey: LayoutKey? {
        guard model.selection == .diskMap, model.diskMap.tree != nil, mapSize.columns > 0, mapSize.rows > 0 else { return nil }
        return model.diskMap.layoutKey(width: Double(mapSize.columns * 8), height: Double(mapSize.rows * 16), scale: 0.4, pixel: 8)
    }

    /// The last frame showed another folder, view or size than it should.
    var isMapStale: Bool { mapKey.map { $0 != model.diskMap.layout?.key } ?? false }

    func layOutMap() async {
        if let key = mapKey, model.diskMap.layout?.key != key { await model.diskMap.prepareLayout(key, isAnimated: !reducesMotion) }
    }

    private func visit(_ screen: SidebarItem) {
        switch screen {
        case .overview: model.refreshVolume()
        case .diskMap, .agent, .duplicates: break
        case .clean: Task { await model.clean.scanIfNeeded() }
        case .startup: Task { await model.startup.reload() }
        case .memory: Task { await model.memory.refresh() }
        case .uninstall, .debloat: Task { await loadApps(again: false) }
        case .history: Task { await model.history.reload() }
        }
    }

    // MARK: Keys

    func press(_ key: TerminalKey) {
        if key == .control("c") { isDone = true; return }
        // Keys can arrive together, with no frame between them: the next question is a new one, even with the same words.
        if dialog == nil { dialogShown = nil }
        if case .mouse(let mouse) = key { return point(mouse) }
        // Nobody answers a question that does not show.
        if isTooSmall { isDone = key == .character("q"); return }
        if showsHelp { showsHelp = false; return }
        if let dialog { return press(key, in: dialog) }
        if model.selection == .diskMap, model.diskMap.skipFall() { return }
        if isFiltering { return type(key) }
        switch key {
        case .character("q"): isDone = true
        case .character("?"): showsHelp = true
        case .character(let digit) where "0"..."9" ~= digit:
            if let screen = SidebarItem.allCases.first(where: { $0.digit == digit }) { show(screen) }
        case .up, .character("k"): move(-1)
        case .down, .character("j"): move(1)
        case .pageUp: move(-pageSize)
        case .pageDown: move(pageSize)
        case .home, .character("g"): move(-.max)
        case .end, .character("G"): move(.max)
        case .character(" "): cursorRow?.space?()
        case .enter: cursorRow?.enter?()
        case .character("o"): cursorRow?.url?.revealInFinder()
        case .character("r"): rescan()
        default: pressOnScreen(key)
        }
    }

    func show(_ screen: SidebarItem) {
        model.selection = screen
        isInDetail = false
        isFiltering = false
    }

    private func point(_ mouse: TerminalMouse) {
        pointer = (mouse.x, mouse.y)
        let under = targets.reversed().filter { $0.area.contains(mouse.x, mouse.y) }
        hovered = under.first { $0.click != nil }?.id
        switch mouse.action {
        case .move: break
        case .click: under.first { $0.click != nil }?.click?(mouse)
        case .secondClick: under.first { $0.secondClick != nil }?.secondClick?(mouse)
        case .wheelUp, .wheelDown: under.first { $0.wheel != nil }?.wheel?(mouse, mouse.action == .wheelUp ? -1 : 1)
        }
    }

    /// One turn of the wheel is one step on a map, however many events a trackpad sends for it.
    func isNewWheelTurn() -> Bool {
        defer { lastWheel = MapClock.now }
        return MapClock.now - lastWheel > 0.24
    }

    func isHot(_ id: String) -> Bool { hovered == id }

    func addTarget(_ area: Area, _ id: String, click: ((TerminalMouse) -> Void)? = nil, secondClick: ((TerminalMouse) -> Void)? = nil, wheel: ((TerminalMouse, Int) -> Void)? = nil) {
        targets.append(TerminalTarget(area: area, id: id, click: click, secondClick: secondClick, wheel: wheel))
    }

    private func press(_ key: TerminalKey, in dialog: TerminalDialog) {
        switch key {
        case .up, .character("k"): dialogOffset = max(0, dialogOffset - 1)
        case .down, .character("j"): dialogOffset += 1
        case .pageUp: dialogOffset = max(0, dialogOffset - pageSize)
        case .pageDown: dialogOffset += pageSize
        case .character(let character) where character == dialog.option?.key: dialog.option?.press()
        case .character("x") where dialog.isWorking: dialog.onStop?()
        // Never Return: it is the key people press without reading. And not before the question was drawn: keys typed ahead
        // were meant for something else.
        case .character("y") where dialog.confirm != nil && dialog.canConfirm && !dialog.isWorking && dialogShown?.stage == dialog.stage: dialog.onConfirm()
        case .escape, .character("n"), .character("q"): close(dialog)
        case .enter where dialog.confirm == nil: close(dialog)
        default: break
        }
    }

    private func close(_ dialog: TerminalDialog) {
        guard !dialog.isWorking else { return }
        dialog.onClose()
        dialogOffset = 0
    }

    private func type(_ key: TerminalKey) {
        func edit(_ change: (inout String) -> Void) {
            switch model.selection {
            case .clean: change(&model.clean.query)
            case .duplicates: change(&folder); isFolderMissing = false
            default: editAppFilter(change)
            }
        }
        switch key {
        case .character(let character): edit { $0.append(character) }
        case .paste(let text): edit { $0 += model.selection == .duplicates ? Self.unquoted(text) : text }
        case .backspace: edit { if !$0.isEmpty { $0.removeLast() } }
        case .escape: edit { $0 = "" }; isFiltering = false
        case .enter where model.selection == .duplicates: compareTypedFolder()
        // The rest of a typed path must not become keys.
        case .enter, .up, .down: isFiltering = model.selection == .duplicates
        default: break
        }
    }

    private func rescan() {
        switch model.selection {
        case .overview, .diskMap: model.rescan()
        case .clean: Task { await model.clean.scan() }
        case .duplicates: if !model.duplicates.isScanning { model.duplicates.scan() }
        case .startup: Task { await model.startup.reload() }
        case .memory: Task { await model.memory.refresh() }
        case .uninstall, .debloat: Task { await loadApps(again: true) }
        case .history: Task { await model.history.reload() }
        case .agent: model.agent.reload()
        }
    }

    private func pressOnScreen(_ key: TerminalKey) {
        switch (model.selection, key) {
        case (.overview, .character("h")), (.diskMap, .character("h")): model.scan(.home)
        case (.overview, .character("d")), (.diskMap, .character("d")): model.scan(.startupDisk)
        case (.overview, .character("U")): showsUpdates = model.updates.canCheck
        case (.overview, .character("x")), (.diskMap, .character("x")): model.stopScan()
        case (.diskMap, .right): cursorRow?.enter?()
        case (.diskMap, .character("v")): showNextMapStyle()
        case (.diskMap, .left), (.diskMap, .backspace): model.diskMap.goUp()
        case (.diskMap, .escape): model.diskMap.spotlight = nil
        case (.diskMap, .character("m")): model.diskMap.beginReview()
        case (.clean, .character("/")): isFiltering = true
        case (.clean, .character("a")):
            // The whole group the cursor is in.
            if let group = model.clean.groups.first(where: { $0.items.contains { $0.url == cursorRow?.url } }) {
                model.clean.setAll(!group.cleanable.allSatisfy(model.clean.isChecked), in: group)
            }
        case (.clean, .character("m")): model.clean.beginReview()
        case (.duplicates, _): pressInDuplicates(key)
        case (.memory, .character("m")): model.memory.beginReview()
        case (.history, .character("u")):
            if let id = cursorRow?.id.flatMap(UUID.init(uuidString:)), model.history.batches.first(where: { $0.id == id })?.canUndo == true {
                Task { await model.history.undo(id) }
            }
        case (.agent, .character("m")): approving = model.agent.canDecide && model.agent.current?.chosen.isEmpty == false ? model.agent.current : nil
        case (.agent, .character("d")): model.agent.decline()
        case (.agent, .character("l")):
            if let item = model.agent.current?.items.first(where: { $0.path == cursorRow?.id }) { model.locate(item.url, item.card.why ?? item.card.effect) }
        case (.agent, .left), (.agent, .escape), (.agent, .backspace): model.agent.close()
        case (.uninstall, _), (.debloat, _): pressInApps(key)
        default: break
        }
    }

    func next<Option: CaseIterable & Equatable>(_ option: Option) -> Option {
        let all = Array(Option.allCases)
        return all[(all.firstIndex(of: option)! + 1) % all.count]
    }

    // MARK: Cursor

    var cursorRow: TerminalRow? {
        let rows = (lists[pane] ?? []).filter { $0.id != nil }
        return rows.first { $0.id == cursors[pane] } ?? rows.first
    }

    private func move(_ offset: Int) {
        let rows = (lists[pane] ?? []).filter { $0.id != nil }
        guard !rows.isEmpty else { return }
        let current = rows.firstIndex { $0.id == cursors[pane] } ?? 0
        let target = offset == .max ? rows.count - 1 : offset == -.max ? 0 : min(max(current + offset, 0), rows.count - 1)
        setCursor(rows[target].id, in: pane)
    }

    func setCursor(_ id: String?, in name: String) {
        cursors[name] = id
        if name == SidebarItem.uninstall.rawValue { selectApp(lists[name]?.first { $0.id == id }?.url) }
        if name == SidebarItem.diskMap.rawValue { selectOnMap(id) }
    }

    /// A click on a row chooses it, one on its mark ticks it, and one on the chosen row opens it.
    private func click(_ row: TerminalRow, in name: String, isOnMark: Bool) {
        isFiltering = false
        let wasChosen = pane == name && cursorRow?.id == row.id
        if model.selection == .uninstall { isInDetail = name == "uninstall-detail" }
        setCursor(row.id, in: name)
        if isOnMark, let space = row.space { space() } else if row.opensOnClick || wasChosen { row.enter?() }
    }

    /// What a line of the Disk Map's list stands for.
    func mapItem(_ id: String?) -> MapItem? {
        model.diskMap.listRows.first { String($0.id) == id }.flatMap { row in
            switch row.kind {
            case .node(let node): .node(node)
            case .smallerItems(let members): .smallerItems(parent: model.diskMap.focus, members: members)
            case .more, .folderEntries, .inTrash: nil
            }
        }
    }

    private func selectOnMap(_ id: String?) {
        model.diskMap.select(mapItem(id))
        seenMapSelection = model.diskMap.selection
    }

    /// Opening a folder, going up or a spotlight moves the map's selection; the cursor follows it.
    func followMapSelection() {
        let map = model.diskMap
        guard map.selection != seenMapSelection || map.focus != seenMapFocus else { return }
        seenMapSelection = map.selection
        seenMapFocus = map.focus
        switch map.selection {
        case .node(let node): cursors[SidebarItem.diskMap.rawValue] = String(node)
        case .smallerItems: cursors[SidebarItem.diskMap.rawValue] = String(ListRow.smallerItemsID)
        case nil: cursors[SidebarItem.diskMap.rawValue] = nil
        }
    }

    // MARK: Drawing

    func render(columns: Int, rows: Int) -> TerminalCanvas {
        var canvas = TerminalCanvas(columns: columns, rows: rows)
        targets = []
        isTooSmall = columns < Self.minimumSize.columns || rows < Self.minimumSize.rows
        guard !isTooSmall else {
            canvas.put("macontrol needs \(Self.minimumSize.columns)x\(Self.minimumSize.rows); this window is \(columns)x\(rows).", x: 0, y: 0)
            return canvas
        }
        let side = sidebar(&canvas)
        lists = [:]
        drawScreen(Area(x: side + 1, y: 0, width: columns - side - 2, height: rows - 1), on: &canvas)
        keyLine(x: side + 2, &canvas)
        if showsHelp {
            draw(help, on: &canvas)
        } else if let dialog {
            draw(dialog, on: &canvas)
        } else {
            dialogShown = nil
        }
        hovered = pointer.flatMap { pointer in targets.last { $0.click != nil && $0.area.contains(pointer.x, pointer.y) }?.id }
        return canvas
    }

    /// Returns its width.
    private func sidebar(_ canvas: inout TerminalCanvas) -> Int {
        let isWide = canvas.columns >= 100, isTall = canvas.rows >= 27, width = isWide ? 22 : 17
        canvas.fill(Area(x: 0, y: 0, width: width, height: canvas.rows), Orbit.side)
        if isWide, isTall {
            let parts = [(0.0, 0.44), (0.44, 0.63), (0.63, 0.78), (0.78, 1.0)].enumerated().map { index, part in
                TerminalRings.Piece(start: part.0 * 2 * .pi, end: part.1 * 2 * .pi, inner: 1.2, outer: 3.7, color: Orbit.branch(index))
            }
            var pixels = [UInt32](repeating: Orbit.side, count: 9 * 8)
            TerminalRings(parts).paint(on: &pixels, width: 9, centerX: 4.5, centerY: 4)
            canvas.draw(pixels, in: Area(x: 1, y: 1, width: 9, height: 4))
            canvas.put("macontrol", x: 11, y: 2, style: .bold)
        } else {
            canvas.put("macontrol", x: 2, y: 1, style: .bold)
        }
        // Two lines for each screen where there is room, so the chosen one gets a box around it.
        let first = isWide && isTall ? 6 : 3, count = SidebarItem.allCases.count, step = canvas.rows >= first + count * 2 + 5 ? 2 : 1
        for (index, item) in SidebarItem.allCases.enumerated() {
            let isShown = item == model.selection, id = "screen-\(index)", y = first + index * step
            let box = step == 2 ? Area(x: 1, y: y - 1, width: width - 2, height: 3) : Area(x: 1, y: y, width: width - 2, height: 1)
            if isShown || isHot(id) { canvas.card(box, isShown ? Orbit.accent : Orbit.row) }
            addTarget(Area(x: 1, y: y, width: width - 2, height: step), id, click: { [weak self] _ in self?.show(item) })
            canvas.put(String(item.digit), x: 3, y: y, style: isShown ? TerminalStyle(foreground: Orbit.ink) : .dim)
            canvas.put(item.title, x: 6, y: y, style: isShown ? TerminalStyle(foreground: Orbit.ink, isBold: true) : .plain)
            if item == .agent, model.agent.waitingCount > 0 {
                canvas.pill("\(model.agent.waitingCount)", x: width - 5, y: y, style: TerminalStyle(foreground: isShown ? Orbit.text : Orbit.ink, isBold: true), color: isShown ? 0x06305c : Orbit.caution)
            }
        }
        if let volume = model.volume, canvas.rows - 5 > first + count * step {
            let y = canvas.rows - 4, used = 1 - Double(min(volume.available, volume.capacity)) / Double(max(volume.capacity, 1))
            let taken = canvas.put(volume.available.formattedBytes, x: 2, y: y, style: .bold)
            canvas.put("free", x: 3 + taken, y: y, width: width - taken - 4, style: .dim)
            canvas.bar(x: 2, y: y + 1, width: width - 4, share: used, color: Orbit.accent, track: Orbit.row)
            canvas.put("of \(volume.capacity.formattedBytes)", x: 2, y: y + 2, width: width - 3, style: .dim)
        }
        return width
    }

    /// What the keys do here. A click on one is the key.
    private func keyLine(x: Int, _ canvas: inout TerminalCanvas) {
        let hints: [(String, String, TerminalKey)] = isFiltering ? [("Return", model.selection == .duplicates ? "Compare" : "Done", .enter), ("Esc", model.selection == .duplicates ? "Cancel" : "Clear", .escape)] : keys + [("?", "Keys", .character("?")), ("q", "Quit", .character("q"))]
        var x = x
        let y = canvas.rows - 1
        for (name, words, key) in hints {
            let width = TerminalCanvas.width(of: name) + TerminalCanvas.width(of: words) + 3
            // The way to every other key always has its place.
            guard x + width + (name == "?" || name == "q" || isFiltering ? 0 : 10) < canvas.columns else { continue }
            let id = "key-\(name)", isHot = isHot(id)
            canvas.pill(name, x: x, y: y, style: TerminalStyle(foreground: isHot ? Orbit.ink : Orbit.text, isBold: true), color: isHot ? Orbit.accent : Orbit.row)
            canvas.put(words, x: x + TerminalCanvas.width(of: name) + 3, y: y, style: isHot ? .plain : .dim)
            addTarget(Area(x: x, y: y, width: width, height: 1), id, click: { [weak self] _ in self?.press(key) })
            x += width + 2
        }
    }

    /// One line high, or three with a box. Returns its width.
    @discardableResult
    func button(_ words: String, _ id: String, x: Int, y: Int, width: Int? = nil, height: Int = 1, isMain: Bool = false, isEnabled: Bool = true, on canvas: inout TerminalCanvas, action: @escaping () -> Void) -> Int {
        let area = Area(x: x, y: y, width: width ?? TerminalCanvas.width(of: words) + 2, height: height), isHot = isHot(id) && isEnabled
        canvas.card(area, !isEnabled ? Orbit.row : isMain ? (isHot ? Orbit.bright : Orbit.accent) : isHot ? Orbit.raised : Orbit.line)
        canvas.put(words, centeredIn: area.inset(1, 0), y: y + height / 2, style: TerminalStyle(foreground: !isEnabled ? Orbit.dim : isMain ? Orbit.ink : Orbit.text, isBold: isMain))
        if isEnabled { addTarget(area, id, click: { _ in action() }) }
        return area.width
    }

    /// A list with its cursor, scrolled so the cursor's line shows, with the notes under it if they fit.
    func draw(_ rows: [TerminalRow], pane name: String, in area: Area, ground: UInt32 = Orbit.background, hasCursor: Bool = true, on canvas: inout TerminalCanvas) {
        lists[name] = rows
        guard area.height > 0, area.width > 4 else { return }
        if name == pane { pageSize = max(1, area.height - 1) }
        let cursor = !hasCursor ? nil : rows.firstIndex { $0.id != nil && $0.id == cursors[name] } ?? rows.firstIndex { $0.id != nil }
        // The first line of every row.
        var tops: [Int] = [], count = 0
        for row in rows {
            tops.append(count)
            count += row.share == nil ? 1 : 2
        }
        let most = max(0, count - area.height), cursorID = cursor.flatMap { rows[$0].id }
        var offset = scrolls[name]?.offset ?? 0
        if let cursor, scrolls[name]?.cursor != cursorID {
            var last = cursor
            while last + 1 < rows.count, rows[last + 1].id == nil, rows[last + 1].mark == .none, tops[last + 1] - tops[cursor] < area.height { last += 1 }
            let end = (last + 1 < rows.count ? tops[last + 1] : count)
            offset = max(offset, end - area.height)
            offset = min(offset, max(0, tops[cursor] - (rows[cursor].group == nil ? 0 : 1)))
            if rows[..<cursor].allSatisfy({ $0.id == nil }), tops[cursor] < area.height { offset = 0 }
        }
        offset = min(max(offset, 0), most)
        scrolls[name] = (offset, cursorID)
        addTarget(area, "list-\(name)", wheel: { [weak self] _, step in self?.scrolls[name]?.offset += step * 2 })

        let list = Area(x: area.x, y: area.y, width: area.width - (most > 0 ? 1 : 0), height: area.height)
        for (index, row) in rows.enumerated() where tops[index] >= offset && tops[index] < offset + area.height {
            draw(row, isCursor: index == cursor, isChosenGroup: row.group != nil && row.group == cursorID, pane: name, ground: ground,
                 edges: (index == 0 || rows[index - 1].group != row.group, index + 1 == rows.count || rows[index + 1].group != row.group),
                 at: Area(x: list.x, y: area.y + tops[index] - offset, width: list.width, height: 1), hasLine: tops[index] + 1 < offset + area.height, on: &canvas)
        }
        if most > 0 {
            let size = max(1, area.height * area.height / count), top = (area.height - size) * offset / most
            for line in 0..<area.height { canvas.edge(area.right - 1, area.y + line, "▐", line >= top && line < top + size ? Orbit.raised : Pixel.mix(ground, Orbit.line, 0.4)) }
        }
    }

    private func draw(_ row: TerminalRow, isCursor: Bool, isChosenGroup: Bool, pane name: String, ground: UInt32, edges: (first: Bool, last: Bool), at line: Area, hasLine: Bool, on canvas: inout TerminalCanvas) {
        let hasFocus = name == pane, id = "row-\(name)-\(row.id ?? row.group ?? "")", isHot = isHot(id) && (row.id != nil || row.group != nil)
        var ground = ground
        if row.group != nil {
            ground = isChosenGroup ? Orbit.panel : isHot ? 0x23262c : Orbit.card
            if edges.first || edges.last {
                for x in line.x..<line.right { canvas.edge(x, line.y, edges.first ? "▄" : "▀", ground) }
            } else {
                canvas.fill(line, ground)
                if isChosenGroup { canvas.edge(line.x, line.y, "▌", Orbit.accent) }
            }
        } else if isCursor || isHot {
            canvas.card(line, isCursor ? Orbit.row : Orbit.panel)
            if isCursor, hasFocus { canvas.edge(line.x, line.y, "▐", Orbit.accent) }
        }
        var x = line.x + 2 + row.indent
        let end = line.right - 2
        let mark: (String, UInt32)? = switch row.mark {
        case .none: nil
        case .on: ("●", Orbit.accent)
        case .off: ("○", Orbit.dim)
        case .unavailable: ("–", Orbit.dim)
        case .trash: ("✓", Orbit.safe)
        }
        if row.id != nil || row.group != nil {
            let markEnd = mark != nil && row.id != nil ? x + 2 : x
            let target = row.id != nil ? row : lists[name]?.first { $0.id == row.group } ?? row
            addTarget(line, id, click: { [weak self] mouse in self?.click(target, in: name, isOnMark: target.mark != .none && mouse.x < markEnd) }, secondClick: { [weak self] _ in
                self?.setCursor(target.id, in: name)
                // A row with a switch of its own is not ticked, so this must not switch it.
                if target.button == nil { target.space?() }
            })
            if row.share != nil, hasLine { targets[targets.count - 1].area.height = 2 }
        }
        if let (symbol, color) = mark {
            canvas.put(symbol, x: x, y: line.y, style: TerminalStyle(foreground: color))
            x += 3
        } else if let color = row.color {
            canvas.put("●", x: x, y: line.y, style: TerminalStyle(foreground: color))
            x += 2
        }
        var right = end
        if let button = row.button {
            right -= TerminalCanvas.width(of: button.words) + 2
            self.button(button.words, "button-\(row.id ?? "")", x: right, y: line.y, on: &canvas, action: button.press)
            right -= 2
        }
        if !row.trailing.isEmpty {
            canvas.put(row.trailing, endingAt: right, y: line.y, style: row.trailingStyle)
            right -= TerminalCanvas.width(of: row.trailing) + 2
        }
        if let tag = row.tag {
            // Sizes are at most 10 characters, so the tags are in one column.
            let color = tag == .safe ? Orbit.safe : tag == .review ? Orbit.caution : Orbit.dim
            right = min(right, end - 11) - 8
            canvas.pill(tag.title, x: right, y: line.y, style: TerminalStyle(foreground: color), color: Pixel.mix(canvas.ground(right, line.y), color, 0.16))
            right -= 1
        }
        var style = row.style
        if isCursor { style.isBold = true }
        let start = x
        if let label = row.label {
            canvas.put(label, x: x, y: line.y, style: .dim)
            x += 12
        }
        x += canvas.put(row.text, x: x, y: line.y, width: max(0, right - x), style: style, middle: true)
        if !row.detail.isEmpty, right - x > 8 { canvas.put(row.detail, x: x + 2, y: line.y, width: right - x - 2, style: .dim, middle: true) }
        if let share = row.share, hasLine {
            let width = end - start, filled = Int((Double(width) * min(max(share, 0), 1)).rounded())
            for column in 0..<max(width, 0) { canvas.edge(start + column, line.y + 1, "▔", column < filled ? row.color ?? Orbit.accent : Orbit.line) }
        }
    }

    private func draw(_ dialog: TerminalDialog, on canvas: inout TerminalCanvas) {
        // Nothing behind the question can be clicked.
        targets = []
        canvas.shade(0.55)
        let width = min(canvas.columns - 4, 88), inner = width - 8
        var head: [(String, TerminalStyle)] = TerminalCanvas.wrap(dialog.title, to: inner).map { ($0, .bold) }
        for line in dialog.lines { head += TerminalCanvas.wrap(line, to: inner).map { ($0, .dim) } }
        if let warning = dialog.warning { head += TerminalCanvas.wrap(warning, to: inner).map { ($0, .caution) } }
        head = Array(head.prefix(canvas.rows - 10))
        let listHeight = min(dialog.rows.count, max(1, canvas.rows - head.count - 9))
        let height = head.count + listHeight + (dialog.rows.isEmpty ? 6 : 7)
        let box = Area(x: (canvas.columns - width) / 2, y: max(0, (canvas.rows - height) / 2), width: width, height: height)
        canvas.card(box, Orbit.panel)
        for (line, (text, style)) in head.enumerated() { canvas.put(text, x: box.x + 4, y: box.y + 1 + line, style: style) }
        dialogOffset = min(dialogOffset, max(0, dialog.rows.count - listHeight))
        for (line, row) in dialog.rows.dropFirst(dialogOffset).prefix(listHeight).enumerated() {
            draw(row, isCursor: false, isChosenGroup: false, pane: "dialog", ground: Orbit.panel, edges: (false, false),
                 at: Area(x: box.x + 2, y: box.y + head.count + 2 + line, width: width - 4, height: 1), hasLine: false, on: &canvas)
        }
        addTarget(box, "dialog", wheel: { [weak self] _, step in self.map { $0.dialogOffset = max(0, $0.dialogOffset + step * 2) } })

        if dialogShown?.stage != dialog.stage { dialogShown = (dialog.stage, MapClock.now) }
        // The second half of a double click is no answer, and no Stop or Close on what came up in the same place.
        func onceSeen(_ act: @escaping () -> Void) -> () -> Void {
            { [weak self] in if let shown = self?.dialogShown, MapClock.now - shown.time > 0.4 { act() } }
        }
        let y = box.bottom - 4
        guard !dialog.isWorking else {
            canvas.put("Working…", x: box.x + 4, y: y + 1, style: .bold)
            if let stop = dialog.onStop { button("x  Stop", "stop", x: box.x + 15, y: y, width: 13, height: 3, on: &canvas, action: onceSeen(stop)) }
            return
        }
        var x = box.x + 3
        if let confirm = dialog.confirm {
            x += 1 + button("y  \(confirm)", "confirm", x: x, y: y, width: TerminalCanvas.width(of: confirm) + 9, height: 3, isMain: true, isEnabled: dialog.canConfirm, on: &canvas, action: onceSeen(dialog.onConfirm))
        }
        let close = { [weak self] in self?.close(dialog) ?? () }
        x += 1 + button(dialog.confirm == nil ? "Return  Close" : "Esc  Cancel", "close", x: x, y: y, width: 17, height: 3, on: &canvas, action: dialog.confirm == nil ? onceSeen(close) : close)
        if let option = dialog.option {
            let words = "\(option.key)  \(option.words)", room = box.right - x - 3
            if room > 12 { button(TerminalCanvas.fit(words, to: room - 2), "option", x: x, y: y + 1, on: &canvas, action: option.press) }
        } else if dialog.rows.count > listHeight {
            canvas.put("\(dialogOffset + 1)-\(dialogOffset + listHeight) of \(dialog.rows.count)", endingAt: box.right - 4, y: y + 1, style: .dim)
        }
    }

    private var help: TerminalDialog {
        let hasApps = SidebarItem.allCases.contains(.uninstall)
        let keys = [
            (SidebarItem.allCases.count < 10 ? "1-\(SidebarItem.allCases.count)" : "1-9 0", "Switch screens"), ("↑ ↓ j k", "Move"),
            ("Space", "Tick or untick; on the Disk Map, add to the Discard Pile; in Startup, on or off"), ("Return", "Open"),
            ("← →", "Out of and into a folder or a list"), ("v", "Disk Map: Sunburst, Treemap or Cosmos"), ("m", "Move \(hasApps ? "to the \(Here.trash) or uninstall what is ticked" : "what is ticked to the \(Here.trash)"); asks first"),
            ("u", "Put a History entry back"), ("d", "Agent: decline the plan. Disk Map: scan the startup disk"), ("h", "Scan your home folder"),
            ("l", "Agent: show the item on the Disk Map"), ("/", hasApps ? "Filter Clean and Uninstall" : "Filter Clean"),
            ("o", "Reveal in \(Here.fileManager)"), ("r", "Scan again"), ("f", "Duplicates: compare another folder" + (hasApps ? ". Uninstall: which apps" : "")), ("q", "Quit"),
            ("Mouse", "Click to choose and open, right click to tick, wheel to scroll or fly"),
        ] + (model.updates.canCheck ? [("U", "Overview: look for a new version, or stop looking")] : []) + (hasApps ? [("s", "Uninstall: the order of the apps")] : [])
        return TerminalDialog(
            title: "Keys", rows: keys.map { TerminalRow(text: $0.0.padding(toLength: 9, withPad: " ", startingAt: 0) + $0.1) }, onClose: { [weak self] in self?.showsHelp = false }
        )
    }

    /// The Disk Map drawing tells `tick` how much room there is.
    func setMapSize(columns: Int, rows: Int) { mapSize = (columns, rows) }
}

import AgentKit
import Foundation
import MacontrolCore

/// One line of a list. The cursor stops on lines with an `id`.
struct TerminalRow {
    enum Mark { case none, on, off, unavailable, trash }

    var id: String?
    var mark = Mark.none
    var text: String
    var style = TerminalStyle.plain
    /// Dimmed, after `text`.
    var detail = ""
    var trailing = ""
    var trailingStyle = TerminalStyle.plain
    var indent = 0
    /// What Finder shows for this line.
    var url: URL?
    var space: (() -> Void)?
    var enter: (() -> Void)?

    static func note(_ text: String, indent: Int = 4, style: TerminalStyle = .dim, width: Int) -> [TerminalRow] {
        TerminalCanvas.wrap(text, to: max(width - indent, 8)).map { TerminalRow(text: $0, style: style, indent: indent) }
    }

    static func header(_ text: String, trailing: String = "") -> TerminalRow {
        TerminalRow(text: text, style: .bold, trailing: trailing, trailingStyle: .bold)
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
    var isWorking = false
    var option: Option?
    var onConfirm: () -> Void = {}
    var onClose: () -> Void
}

/// The app's seven screens as text: same models, same order, same words. Draws into a canvas and answers to keys.
final class TerminalUI {
    static let sidebarWidth = 17
    static let minimumSize = (columns: 72, rows: 18)

    let model: AppModel
    private(set) var isDone = false
    /// The line the cursor is on, by screen and pane, so a list that changes under it does not move it to another item.
    var cursors: [String: String] = [:]
    /// Uninstall's right side, Debloat has none.
    var isInDetail = false
    var isFiltering = false
    var showsHelp = false
    /// The Agent plan the user is asked about, as it was when the question opened.
    var approving: AgentSession?
    private var dialogOffset = 0
    /// The last frame's lines, which keys act on: what the user saw.
    var lists: [String: [TerminalRow]] = [:]
    private var pageSize = 10
    private var mapSize = (columns: 0, rows: 0)
    private var seenMapSelection: MapItem?
    private var seenMapFocus = -1
    private var ticks = 0
    private var visited: SidebarItem?
    private var estimate: (key: CleanModel.EstimateKey, task: Task<Void, Never>)?
    private var planTask: (app: URL?, task: Task<Void, Never>)?

    init(model: AppModel) {
        self.model = model
        model.diskMap.style = .treemap
    }

    /// The list the arrow keys move in.
    var pane: String { model.selection == .uninstall && isInDetail ? "uninstall-detail" : model.selection.rawValue }

    // MARK: Background work

    /// Four times a second: starts what the current screen needs and follows the agent's sessions.
    func tick() async {
        if visited != model.selection {
            visited = model.selection
            visit(model.selection)
        }
        if ticks.isMultiple(of: 4) { model.agent.reload() }
        ticks += 1
        if model.selection == .clean, let key = model.clean.estimateKey, key != estimate?.key {
            estimate?.task.cancel()
            estimate = (key, Task { await model.clean.refreshEstimate() })
        }
        if model.selection == .uninstall, planTask?.app != model.uninstall.selectedApp {
            planTask?.task.cancel()
            planTask = (model.uninstall.selectedApp, Task { await model.uninstall.loadPlan() })
        }
        await layOutMap()
    }

    /// The map's tiles for the space the last frame gave it.
    func layOutMap() async {
        guard model.diskMap.tree != nil, mapSize.columns > 0, mapSize.rows > 0 else { return }
        // A cell is 8 by 16 points, so a folder's 16-point header is one line. The scale merges tiles under about five cells.
        let key = model.diskMap.layoutKey(width: Double(mapSize.columns * 8), height: Double(mapSize.rows * 16), scale: 0.4)
        if model.diskMap.layout?.key != key { await model.diskMap.prepareLayout(key) }
    }

    private func visit(_ screen: SidebarItem) {
        switch screen {
        case .overview: model.refreshVolume()
        case .diskMap, .agent: break
        case .clean: Task { await model.clean.scanIfNeeded() }
        case .uninstall:
            Task {
                await model.uninstall.loadApps()
                await model.uninstall.measureAll()
            }
        case .debloat: Task { await model.debloat.load() }
        case .history: Task { await model.history.reload() }
        }
    }

    // MARK: Keys

    func press(_ key: TerminalKey) {
        if key == .control("c") { isDone = true; return }
        if showsHelp { showsHelp = false; return }
        if let dialog { return press(key, in: dialog) }
        if isFiltering { return type(key) }
        switch key {
        case .character("q"): isDone = true
        case .character("?"): showsHelp = true
        case .character(let digit) where "1"..."7" ~= digit: show(SidebarItem.allCases[digit.wholeNumberValue! - 1])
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

    private func show(_ screen: SidebarItem) {
        model.selection = screen
        isInDetail = false
    }

    private func press(_ key: TerminalKey, in dialog: TerminalDialog) {
        switch key {
        case .up, .character("k"): dialogOffset = max(0, dialogOffset - 1)
        case .down, .character("j"): dialogOffset += 1
        case .pageUp: dialogOffset = max(0, dialogOffset - pageSize)
        case .pageDown: dialogOffset += pageSize
        case .character(let character) where character == dialog.option?.key: dialog.option?.press()
        // Never Return: it is the key people press without reading.
        case .character("y") where dialog.confirm != nil && !dialog.isWorking: dialog.onConfirm()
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
            if model.selection == .clean { change(&model.clean.query) } else { change(&model.uninstall.query) }
        }
        switch key {
        case .character(let character): edit { $0.append(character) }
        case .backspace: edit { if !$0.isEmpty { $0.removeLast() } }
        case .escape: edit { $0 = "" }; isFiltering = false
        case .enter, .up, .down: isFiltering = false
        default: break
        }
    }

    private func rescan() {
        switch model.selection {
        case .overview, .diskMap: model.rescan()
        case .clean: Task { await model.clean.scan() }
        case .uninstall: Task { await model.uninstall.rescan() }
        case .debloat: Task { await model.debloat.rescan() }
        case .history: Task { await model.history.reload() }
        case .agent: model.agent.reload()
        }
    }

    private func pressOnScreen(_ key: TerminalKey) {
        switch (model.selection, key) {
        case (.overview, .character("h")), (.diskMap, .character("h")): model.scan(.home)
        case (.overview, .character("d")), (.diskMap, .character("d")): model.scan(.startupDisk)
        case (.overview, .character("x")), (.diskMap, .character("x")): model.stopScan()
        case (.diskMap, .right): cursorRow?.enter?()
        case (.diskMap, .left), (.diskMap, .backspace): model.diskMap.goUp()
        case (.diskMap, .escape): model.diskMap.spotlight = nil
        case (.diskMap, .character("m")): model.diskMap.beginReview()
        case (.clean, .character("/")), (.uninstall, .character("/")): isFiltering = true
        case (.clean, .character("a")):
            if let group = model.clean.groups.first(where: { $0.items.contains { $0.url == cursorRow?.url } }) {
                model.clean.setAll(!group.cleanable.allSatisfy(model.clean.isChecked), in: group)
            }
        case (.clean, .character("m")): model.clean.beginReview()
        case (.uninstall, .right), (.uninstall, .tab): isInDetail = model.uninstall.selected != nil
        case (.uninstall, .left), (.uninstall, .backTab), (.uninstall, .escape): isInDetail = false
        case (.uninstall, .character("f")): model.uninstall.filter = next(model.uninstall.filter)
        case (.uninstall, .character("s")): model.uninstall.sort = next(model.uninstall.sort)
        case (.uninstall, .character("m")): model.uninstall.beginUninstall()
        case (.debloat, .character("m")): model.debloat.beginRemove()
        case (.history, .character("u")):
            if let id = cursorRow?.id.flatMap(UUID.init(uuidString:)), model.history.batches.first(where: { $0.id == id })?.canUndo == true {
                Task { await model.history.undo(id) }
            }
        case (.agent, .character("m")): approving = model.agent.canDecide && model.agent.current?.chosen.isEmpty == false ? model.agent.current : nil
        case (.agent, .character("d")): model.agent.decline()
        case (.agent, .character("l")):
            if let item = model.agent.current?.items.first(where: { $0.path == cursorRow?.id }) { model.locate(item.url, item.card.why ?? item.card.effect) }
        case (.agent, .left), (.agent, .escape), (.agent, .backspace): model.agent.close()
        default: break
        }
    }

    private func next<Option: CaseIterable & Equatable>(_ option: Option) -> Option {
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
        cursors[pane] = rows[target].id
        if model.selection == .uninstall, !isInDetail { model.uninstall.selectedApp = rows[target].url }
        if model.selection == .diskMap { selectOnMap(rows[target].id) }
    }

    private func selectOnMap(_ id: String?) {
        let item: MapItem? = model.diskMap.listRows.first { String($0.id) == id }.flatMap { row in
            switch row.kind {
            case .node(let node): .node(node)
            case .smallerItems(let members): .smallerItems(parent: model.diskMap.focus, members: members)
            case .more, .folderEntries, .inTrash: nil
            }
        }
        model.diskMap.select(item)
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
        guard columns >= Self.minimumSize.columns, rows >= Self.minimumSize.rows else {
            canvas.put("macontrol needs \(Self.minimumSize.columns)x\(Self.minimumSize.rows); this window is \(columns)x\(rows).", x: 0, y: 0)
            return canvas
        }
        sidebar(&canvas)
        let area = Area(x: Self.sidebarWidth + 2, y: 0, width: columns - Self.sidebarWidth - 3, height: rows - 1)
        lists = [:]
        drawScreen(area, on: &canvas)
        keyLine(&canvas)
        if showsHelp { draw(help, on: &canvas) } else if let dialog { draw(dialog, on: &canvas) }
        return canvas
    }

    struct Area {
        var x: Int, y: Int, width: Int, height: Int

        /// Takes lines off the top.
        mutating func cut(_ lines: Int) -> Area {
            let top = Area(x: x, y: y, width: width, height: min(lines, height))
            y += top.height
            height -= top.height
            return top
        }
    }

    private func sidebar(_ canvas: inout TerminalCanvas) {
        canvas.put("macontrol", x: 2, y: 0, style: .bold)
        for (index, item) in SidebarItem.allCases.enumerated() {
            let isShown = item == model.selection
            let style = isShown ? TerminalStyle.selected : .plain
            if isShown { canvas.fill(x: 1, y: index + 2, width: Self.sidebarWidth - 1, style: style) }
            canvas.put("\(index + 1)  \(item.title)", x: 2, y: index + 2, style: style)
            if item == .agent, model.agent.waitingCount > 0 {
                canvas.put("\(model.agent.waitingCount)", endingAt: Self.sidebarWidth - 1, y: index + 2, style: isShown ? style : .caution)
            }
        }
        if let volume = model.volume {
            canvas.put(volume.available.formattedBytes, x: 2, y: canvas.rows - 3, style: .bold)
            canvas.put("available", x: 2, y: canvas.rows - 2, style: .dim)
        }
        canvas.fill(x: Self.sidebarWidth, y: 0, width: 1, height: canvas.rows - 1, "│", style: .dim)
    }

    private func keyLine(_ canvas: inout TerminalCanvas) {
        let words = isFiltering ? "Type to filter   Return done   Esc clear" : keys + "   ? all keys   q quit"
        canvas.put(words, x: 2, y: canvas.rows - 1, style: .dim)
    }

    /// A list with its cursor, scrolled so the cursor's line shows, with the notes under it if they fit.
    func draw(_ rows: [TerminalRow], pane name: String, in area: Area, on canvas: inout TerminalCanvas) {
        lists[name] = rows
        guard area.height > 0 else { return }
        if name == pane { pageSize = max(1, area.height - 1) }
        let cursor = rows.firstIndex { $0.id != nil && $0.id == cursors[name] } ?? rows.firstIndex { $0.id != nil }
        var last = cursor ?? 0
        while last + 1 < rows.count, rows[last + 1].id == nil, rows[last + 1].mark == .none, last + 1 - (cursor ?? 0) < area.height { last += 1 }
        let offset = max(0, min(max(0, last + 1 - area.height), cursor ?? 0))
        for (line, row) in rows.dropFirst(offset).prefix(area.height).enumerated() {
            let isCursor = line + offset == cursor
            draw(row, isCursor: isCursor, hasFocus: name == pane, x: area.x, y: area.y + line, width: area.width, on: &canvas)
        }
        if offset + area.height < rows.count { canvas.put("↓", x: area.x + area.width - 1, y: area.y + area.height - 1, style: .dim) }
        if offset > 0 { canvas.put("↑", x: area.x + area.width - 1, y: area.y, style: .dim) }
    }

    private func draw(_ row: TerminalRow, isCursor: Bool, hasFocus: Bool, x: Int, y: Int, width: Int, on canvas: inout TerminalCanvas) {
        let highlight = isCursor && hasFocus
        func styled(_ style: TerminalStyle) -> TerminalStyle {
            highlight ? TerminalStyle(foreground: .white, background: .accent, isBold: style.isBold) : isCursor ? TerminalStyle(foreground: style.foreground, isBold: true) : style
        }
        if highlight { canvas.fill(x: x, y: y, width: width, style: .selected) }
        var column = x + 1 + row.indent
        let mark = switch row.mark {
        case .none: ""
        case .on: "[x] "
        case .off: "[ ] "
        case .unavailable: " -  "
        case .trash: " ✓  "
        }
        column += canvas.put(mark, x: column, y: y, style: styled(row.mark == .unavailable ? .dim : .plain))
        let end = x + width - 2
        let trailing = TerminalCanvas.width(of: row.trailing)
        let room = end - column - (trailing > 0 ? trailing + 2 : 0)
        column += canvas.put(row.text, x: column, y: y, width: room, style: styled(row.style), middle: true)
        if !row.detail.isEmpty {
            let left = end - column - 2 - (trailing > 0 ? trailing + 2 : 0)
            if left > 6 { canvas.put(row.detail, x: column + 2, y: y, width: left, style: styled(.dim), middle: true) }
        }
        if trailing > 0 { canvas.put(row.trailing, endingAt: end, y: y, style: styled(row.trailingStyle)) }
    }

    private func draw(_ dialog: TerminalDialog, on canvas: inout TerminalCanvas) {
        let width = min(canvas.columns - 4, 84)
        let inner = width - 6
        var head: [(String, TerminalStyle)] = TerminalCanvas.wrap(dialog.title, to: inner).map { ($0, .bold) }
        for line in dialog.lines { head += TerminalCanvas.wrap(line, to: inner).map { ($0, .plain) } }
        if let warning = dialog.warning { head += TerminalCanvas.wrap(warning, to: inner).map { ($0, .caution) } }
        head = Array(head.prefix(canvas.rows - 8))
        let listHeight = min(dialog.rows.count, max(1, canvas.rows - head.count - 7))
        let height = head.count + listHeight + (dialog.rows.isEmpty ? 4 : 5)
        let left = (canvas.columns - width) / 2, top = max(0, (canvas.rows - height) / 2)

        canvas.fill(x: left, y: top, width: width, height: height)
        canvas.fill(x: left, y: top, width: width, "─", style: .dim)
        canvas.fill(x: left, y: top + height - 1, width: width, "─", style: .dim)
        for (corner, x, y) in [("╭", left, top), ("╮", left + width - 1, top), ("╰", left, top + height - 1), ("╯", left + width - 1, top + height - 1)] {
            canvas.put(corner, x: x, y: y, style: .dim)
        }
        for y in top + 1..<top + height - 1 {
            canvas.put("│", x: left, y: y, style: .dim)
            canvas.put("│", x: left + width - 1, y: y, style: .dim)
        }
        for (line, (text, style)) in head.enumerated() { canvas.put(text, x: left + 3, y: top + 1 + line, style: style) }
        dialogOffset = min(dialogOffset, max(0, dialog.rows.count - listHeight))
        for (line, row) in dialog.rows.dropFirst(dialogOffset).prefix(listHeight).enumerated() {
            draw(row, isCursor: false, hasFocus: false, x: left + 2, y: top + head.count + 2 + line, width: width - 3, on: &canvas)
        }
        var words: [String] = []
        if dialog.isWorking {
            words = ["Working…"]
        } else {
            if let confirm = dialog.confirm { words.append("y \(confirm)") }
            if let option = dialog.option { words.append("\(option.key) \(option.words)") }
            words.append(dialog.confirm == nil ? "Return close" : "Esc cancel")
        }
        if dialog.rows.count > listHeight { words.append("↑↓ \(dialogOffset + 1)-\(dialogOffset + listHeight) of \(dialog.rows.count)") }
        canvas.put(words.joined(separator: "   "), x: left + 3, y: top + height - 2, style: .bold)
    }

    private var help: TerminalDialog {
        let keys = [
            ("1-7", "Switch screens"), ("↑ ↓ j k", "Move"), ("Space", "Tick or untick; on the Disk Map, add to the Discard Pile"), ("Return", "Open"),
            ("← →", "Out of and into a folder or a list"), ("m", "Move to the Trash or uninstall what is ticked; asks first"), ("u", "Put a History entry back"),
            ("d", "Agent: decline the plan. Disk Map: scan the startup disk"), ("h", "Scan your home folder"), ("l", "Agent: show the item on the Disk Map"),
            ("/", "Filter Clean and Uninstall"), ("f s", "Uninstall: which apps, and their order"), ("o", "Reveal in Finder"), ("r", "Scan again"), ("q", "Quit"),
        ]
        return TerminalDialog(
            title: "Keys", rows: keys.map { TerminalRow(text: $0.0.padding(toLength: 9, withPad: " ", startingAt: 0) + $0.1) }, onClose: {}
        )
    }

    /// The Disk Map drawing tells `tick` how much room there is.
    func setMapSize(columns: Int, rows: Int) { mapSize = (columns, rows) }
}

import AgentKit
import Cleaner
import Foundation
import MacontrolCore
import Safety

/// What each screen says. The words come from the same places as the window's. The Disk Map is in `TerminalMap`.
extension TerminalUI {
    /// For the last line. A click on one presses the key.
    var keys: [(String, String, TerminalKey)] {
        func key(_ character: Character, _ words: String) -> (String, String, TerminalKey) { (String(character), words, .character(character)) }
        let space = ("Space", "Tick", TerminalKey.character(" ")), open = ("Return", "Open", TerminalKey.enter)
        return switch model.selection {
        case .overview: [open, key("h", "Scan Home"), key("d", "Scan startup disk")] + (model.updates.canCheck ? [key("U", "Updates")] : [])
        case .diskMap where model.diskMap.tree == nil || model.diskMap.isScanning: []
        case .diskMap: (model.diskMap.spotlight == nil ? [] : [("Esc", "Close the note", .escape)])
            + [open, ("←", "Up", .left), key("v", "View"), ("Space", "Discard Pile", .character(" ")), key("m", "Move to \(Here.trash)…")]
        case .clean: [space, key("a", "Whole group"), key("/", "Filter"), key("m", "Review and Clean…")]
        case .duplicates where model.duplicates.isScanning: [key("x", "Stop")]
        case .duplicates where model.duplicates.groups.isEmpty: [key("r", "Compare files"), key("f", "Another folder")]
        case .duplicates: [space, key("a", model.duplicates.hasAllChosen ? "No copies" : "All copies"), key("m", "Remove…"), key("f", "Another folder")]
        case .startup: [("Space", "On or off", .character(" "))]
        case .memory: [space, key("m", "Quit…")]
        case .uninstall, .debloat: appKeys
        case .history: [key("u", "Undo")]
        case .agent: model.agent.current == nil ? [open] : [space, key("l", "Show on Disk Map"), key("d", "Decline"), key("m", "Move to \(Here.trash)…"), ("←", "All plans", .left)]
        }
    }

    func drawScreen(_ area: Area, on canvas: inout TerminalCanvas) {
        switch model.selection {
        case .overview: overview(area, &canvas)
        case .diskMap: diskMap(area, &canvas)
        case .clean: clean(area, &canvas)
        case .duplicates: duplicates(area, &canvas)
        case .startup: startup(area, &canvas)
        case .memory: memory(area, &canvas)
        case .uninstall, .debloat: drawApps(area, &canvas)
        case .history: history(area, &canvas)
        case .agent: agent(area, &canvas)
        }
    }

    // MARK: Parts

    /// The title and what is under it, then a blank line.
    func head(_ title: String, _ lines: [String], _ area: inout Area, _ canvas: inout TerminalCanvas) {
        _ = area.cut(area.height >= 24 ? 1 : 0)
        let top = area.cut(1)
        canvas.put(title, x: top.x + 2, y: top.y, width: top.width - 3, style: .bold)
        for line in lines.flatMap({ TerminalCanvas.wrap($0, to: top.width - 3) }) where !line.isEmpty {
            let next = area.cut(1)
            canvas.put(line, x: next.x + 2, y: next.y, style: .dim)
        }
        _ = area.cut(1)
    }

    /// A few lines at the bottom, where there is no room for a card.
    func foot(_ title: String, _ note: String?, _ area: inout Area, _ canvas: inout TerminalCanvas) {
        guard area.height > 5 else { return }
        // Two lines of a note at most, and one where the list needs the room.
        let wrapped = note.map { TerminalCanvas.wrap($0, to: area.width - 3) } ?? [], lines = wrapped.count == 2 && area.height > 16 ? wrapped : [note].compactMap { $0 }
        let box = area.cutBottom(lines.count + 2)
        canvas.put(title, x: box.x + 2, y: box.y + 1, width: box.width - 3, style: .bold)
        for (index, line) in lines.enumerated() { canvas.put(line, x: box.x + 2, y: box.y + 2 + index, width: box.width - 3, style: .dim) }
    }

    /// A screen with nothing on it yet, and the keys that change that.
    func message(_ title: String, _ text: String, buttons: [(words: String, key: Character)] = [], _ area: Area, _ canvas: inout TerminalCanvas) {
        let lines = TerminalCanvas.wrap(text, to: min(area.width - 4, 64)).filter { !$0.isEmpty }
        var y = area.y + max(0, (area.height - lines.count - 5) * 2 / 5)
        for (index, line) in ([title] + lines).enumerated() where y < area.bottom {
            canvas.put(line, centeredIn: area, y: y, style: index == 0 ? .bold : .dim)
            y += 1
        }
        guard !buttons.isEmpty, y + 3 < area.bottom else { return }
        let widths = buttons.map { TerminalCanvas.width(of: $0.words) + 9 }
        var x = area.x + (area.width - widths.reduce(0, +) - buttons.count + 1) / 2
        for (index, button) in buttons.enumerated() {
            x += 1 + self.button("\(button.key)  \(button.words)", "message-\(button.key)", x: x, y: y + 1, width: widths[index], height: 3, isMain: index == 0, on: &canvas) { [weak self] in self?.press(.character(button.key)) }
        }
    }

    /// A card on the right, when the window is wide enough for one.
    func sideCard(_ area: inout Area, _ canvas: inout TerminalCanvas) -> Area? {
        guard area.width >= 84, area.height >= 22 else { return nil }
        let width = min(max(area.width * 30 / 100, 32), 44), card = Area(x: area.right - width, y: area.y, width: width, height: area.height)
        area.width -= width + 1
        canvas.card(card, Orbit.card)
        return card
    }

    /// A ring of what is chosen, its parts by name, a note, and the button that asks.
    func summary(_ parts: [(name: String, bytes: UInt64, color: UInt32)], rest: UInt64, title: String, note: String, words: String, action: (label: String, isEnabled: Bool, press: () -> Void), in card: Area, _ canvas: inout TerminalCanvas) {
        let inner = card.inset(3, 2), shown = parts.filter { $0.bytes > 0 }
        let slices = shown.map { ($0.bytes, $0.color) } + [(shown.isEmpty ? max(rest, 1) : rest, Orbit.line)]
        let ring = canvas.donut(slices, in: Area(x: inner.x, y: inner.y, width: inner.width, height: min(13, inner.height - 9)), ground: Orbit.card)
        canvas.put(title, centeredIn: inner, y: ring.middle, style: .bold)
        canvas.put(note, centeredIn: inner, y: ring.middle + 1, style: .dim)
        let button = Area(x: card.x + 3, y: card.bottom - 4, width: card.width - 6, height: 3), lines = TerminalCanvas.wrap(words, to: inner.width).prefix(4)
        var y = ring.end + 1
        for part in shown where y < button.y - lines.count - 2 {
            canvas.put("●", x: inner.x, y: y, style: TerminalStyle(foreground: part.color))
            canvas.put(part.bytes.formattedBytes, endingAt: inner.right, y: y, style: .dim)
            canvas.put(part.name, x: inner.x + 2, y: y, width: inner.width - 13)
            y += 1
        }
        for (index, line) in lines.enumerated() where button.y - lines.count - 1 + index >= y { canvas.put(line, x: inner.x, y: button.y - lines.count - 1 + index, style: .dim) }
        self.button(action.label, "act", x: button.x, y: button.y, width: button.width, height: 3, isMain: true, isEnabled: action.isEnabled, on: &canvas, action: action.press)
    }

    func filterLine(_ query: String) -> [String] { isFiltering || !query.isEmpty ? ["Filter: \(query)\(isFiltering ? "▏" : "")"] : [] }

    // MARK: Overview

    private struct Suggestion {
        var id: String
        var title: String
        var bytes: UInt64?
        var words: String
        var action: String
        var enter: () -> Void
    }

    private var suggestions: [Suggestion] {
        let model = model
        var list: [Suggestion] = []
        if let safe = model.overview.safeToClean, !model.clean.isScanning {
            list.append(Suggestion(id: "clean", title: "Safe to clean", bytes: safe.bytes, words: "\(safe.count == 1 ? "1 item" : "\(safe.count) items") that apps recreate on their own.", action: "Review in Clean") { [weak self] in self?.show(.clean) })
        } else {
            let isScanning = model.clean.isScanning
            list.append(Suggestion(id: "clean", title: isScanning ? "Looking for junk…" : "Junk", words: "Caches, logs and build files that apps recreate on their own.", action: isScanning ? "" : "Find Junk") { if !isScanning { model.findJunk() } })
        }
        if let plan = model.agent.sessions.first(where: { $0.state == .waiting }) {
            list.append(Suggestion(id: "agent", title: "\(plan.agent) has a plan", bytes: plan.chosenBytes, words: plan.title + ". It waits for your answer.", action: "See the reasons") { [weak self] in
                model.agent.open(plan.id)
                self?.show(.agent)
            })
        }
        if let update = model.updates.available {
            list.append(Suggestion(id: "update", title: "New: \(update.version)", words: "A new macontrol is out.", action: "Update") { [weak self] in self?.showsUpdates = true })
        }
        return list
    }

    private func overview(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let summary = model.overview, name = SidebarItem.overview.rawValue, isWide = area.width >= 76 && area.height >= 29
        var lines = summary.capacity.map { ["\($0.available.formattedBytes) available of \($0.total.formattedBytes)"] } ?? []
        if model.access.isLimited { lines.append("This terminal has no Full Disk Access, so some folders can't be read. Turn it on in System Settings > Privacy & Security.") }
        let right = Area(x: area.x + max(area.width * 42 / 100, 34) + 1, y: area.y + 1, width: area.width - max(area.width * 42 / 100, 34) - 1, height: area.height - 1)
        if isWide { area.width = right.x - area.x - 1 }
        head(model.volume?.name ?? "Overview", lines, &area, &canvas)

        func color(_ index: Int) -> UInt32 { Orbit.branch(MapPalette.slot(for: index, of: summary.largest.count)) }
        var rows: [TerminalRow] = []
        if model.isScanning {
            rows.append(TerminalRow(text: model.diskMap.progress.map { "\($0.filesVisited.formatted()) items, \($0.bytesVisited.formattedBytes)" } ?? "Scanning…", style: .dim))
        } else if summary.largest.isEmpty {
            rows.append(TerminalRow(id: "scan", text: "Scan Home", detail: "See what takes up space.", opensOnClick: true, enter: { [model] in model.scan(.home) }))
        }
        for (index, item) in summary.largest.enumerated() {
            rows.append(TerminalRow(id: "item-\(item.id)", text: item.name, trailing: item.bytes.formattedBytes, color: color(index), share: item.share, opensOnClick: true, enter: { [model] in model.openInDiskMap(item) }))
        }
        let title = summary.scannedRoot.map { "Largest in \($0)" } ?? "Largest items", suggestions = suggestions
        let actions = suggestions.map { TerminalRow(id: $0.id, text: $0.action.isEmpty ? $0.title : $0.action, detail: $0.action.isEmpty ? "" : $0.title, trailing: $0.bytes?.formattedBytes ?? "", opensOnClick: true, enter: $0.enter) }
        guard isWide else {
            if let capacity = summary.capacity {
                let line = area.cut(2)
                canvas.bar(x: line.x + 1, y: line.y, width: line.width - 2, share: capacity.usedFraction, color: Orbit.accent, track: Orbit.row)
            }
            return draw([.header(title)] + rows + [.blank] + actions, pane: name, in: area, on: &canvas)
        }

        if let capacity = summary.capacity {
            // What the scan found by folder, everything else in use, and what is available.
            let found = summary.largest.enumerated().map { (bytes: $1.bytes, color: color($0)) }, rest = capacity.used - min(found.reduce(0) { $0 + $1.bytes }, capacity.used)
            let note = capacity.purgeable == 0 ? [] : TerminalCanvas.wrap("\(Here.system) can free about \(capacity.purgeable.formattedBytes) more when it needs room. Not counted as available.", to: area.width - 4)
            let ring = canvas.donut(found + [(rest, 0x525863), (capacity.available, 0x26292f)], in: Area(x: area.x, y: area.y, width: area.width, height: area.height - note.count - 2), ground: Orbit.background, thickness: 0.3)
            for (index, line) in note.enumerated() { canvas.put(line, x: area.x + 2, y: ring.end + 1 + index, style: .dim) }
            let parts = capacity.available.formattedBytes.split(whereSeparator: \.isWhitespace)
            var number = String(parts.first ?? "")
            // The exact number is in the title.
            if TerminalCanvas.numberWidth(number) > min(area.width, area.height * 2) * 6 / 10 { number = String(number.prefix(while: \.isNumber)) }
            canvas.number(number, x: area.x + (area.width - TerminalCanvas.numberWidth(number)) / 2, halfRow: ring.middle * 2 - 3)
            canvas.put("\(parts.dropFirst().joined(separator: " ")) available", centeredIn: area, y: ring.middle + 2, style: .dim)
        }

        var column = right
        let list = column.cut(min(rows.count * 2 + 4, column.height - 11))
        canvas.card(list, Orbit.card)
        canvas.put(title, x: list.x + 3, y: list.y + 1, width: list.width - 6, style: .bold)
        let isOnCard = suggestions.contains { $0.id == cursors[name] }
        draw(rows, pane: name, in: Area(x: list.x + 1, y: list.y + 3, width: list.width - 2, height: list.height - 4), ground: Orbit.card, hasCursor: !isOnCard, on: &canvas)
        // The cards are the end of the list, so the arrow keys reach them.
        lists[name] = rows + actions
        let width = (column.width - suggestions.count + 1) / suggestions.count, height = min(11, column.height)
        for (index, suggestion) in suggestions.enumerated() {
            let id = "suggestion-\(suggestion.id)", isChosen = cursors[name] == suggestion.id, card = Area(x: column.x + index * (width + 1), y: column.y, width: index + 1 < suggestions.count ? width : column.width - index * (width + 1), height: height), inner = card.inset(3, 1)
            canvas.card(card, isChosen || isHot(id) ? Orbit.row : Orbit.card)
            addTarget(card, id, click: { [weak self] _ in
                self?.cursors[name] = suggestion.id
                suggestion.enter()
            })
            canvas.put(suggestion.title, x: inner.x, y: inner.y, width: inner.width, style: .dim)
            if let bytes = suggestion.bytes { canvas.size(bytes.formattedBytes, x: inner.x, y: inner.y + 2, width: inner.width) }
            // A size in plain letters leaves more room for the words.
            let first = inner.y + (inner.width < 21 ? 4 : 6)
            for (line, words) in TerminalCanvas.wrap(suggestion.words, to: inner.width).enumerated() where first + line < inner.bottom - 1 { canvas.put(words, x: inner.x, y: first + line, style: .dim) }
            canvas.put(suggestion.action, x: inner.x, y: inner.bottom - 1, width: inner.width, style: TerminalStyle(foreground: Orbit.accent, isBold: true))
        }
    }

    // MARK: Clean

    private func clean(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let clean = model.clean, hasItems = !clean.items.isEmpty || !clean.inTrash.isEmpty
        if hasItems, let card = sideCard(&area, &canvas) {
            let chosen = clean.selectedItems, bytes = chosen.reduce(0) { $0 + $1.measurement.allocated }
            let parts = Dictionary(grouping: chosen, by: \.rule.category).map { (name: $0.key.title, bytes: $0.value.reduce(0) { $0 + $1.measurement.allocated }) }.sorted { ($0.bytes, $1.name) > ($1.bytes, $0.name) }
            summary(
                parts.enumerated().map { ($1.name, $1.bytes, Orbit.branch($0)) }, rest: clean.cleanableBytes - min(bytes, clean.cleanableBytes), title: bytes.formattedBytes, note: chosen.count == 1 ? "1 item" : "\(chosen.count) items",
                words: clean.footnote, action: ("Review and Clean…", !chosen.isEmpty, { clean.beginReview() }), in: card, &canvas
            )
        } else if hasItems {
            foot(clean.selectionSummary, clean.footnote, &area, &canvas)
        }
        head(clean.headline, [clean.subheadline] + filterLine(clean.query), &area, &canvas)
        var rows: [TerminalRow] = []
        if !clean.inTrash.isEmpty {
            rows.append(.header("In \(Here.trash)", trailing: clean.inTrashBytes.formattedBytes))
            rows += clean.inTrash.map { TerminalRow(mark: .trash, text: $0.name, style: .dim, trailing: $0.measurement.allocated.formattedBytes) }
            rows.append(.blank)
        }
        for group in clean.groups {
            rows.append(.header("\(group.category.title), \(group.items.count == 1 ? "1 item" : "\(group.items.count) items")", trailing: group.allocated.formattedBytes))
            for item in group.items {
                rows.append(TerminalRow(
                    id: item.url.path, mark: !item.canClean ? .unavailable : clean.isChecked(item) ? .on : .off, text: item.name, style: item.canClean ? .plain : .dim, detail: item.url.displayPath,
                    tag: item.rule.safety, trailing: (item.measurement.isIncomplete ? "≥ " : "") + item.measurement.allocated.formattedBytes, trailingStyle: item.canClean ? .plain : .dim, url: item.url,
                    space: { clean.toggle([item.url]) }, enter: { clean.toggle([item.url]) }
                ))
                if cursors[SidebarItem.clean.rawValue] == item.url.path { rows += TerminalRow.note("\(item.rule.title): \(item.rule.note)", indent: 3, width: area.width - 5) }
                if let reason = item.skipReason {
                    rows += TerminalRow.note("Skipped: \(reason)", indent: 3, style: .caution, width: area.width - 5)
                } else if let caution = item.caution {
                    rows += TerminalRow.note(caution, indent: 3, width: area.width - 5)
                }
            }
            rows.append(.blank)
        }
        if rows.isEmpty {
            clean.isScanning ? message("Looking through caches, logs and build data…", "", area, &canvas)
                : !clean.query.isEmpty ? message("No results for “\(clean.query)”", "", area, &canvas)
                : message(clean.hasScanned ? "Your \(Here.computer) is tidy" : "Nothing scanned yet", clean.hasScanned ? "No caches, logs or build data were found." : "Scan to see what can be cleaned.", buttons: [("Scan", "r")], area, &canvas)
        }
        draw(rows, pane: SidebarItem.clean.rawValue, in: area, on: &canvas)
    }

    // MARK: History

    private func history(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let history = model.history
        guard !history.entries.isEmpty else {
            return message("Nothing removed yet", "Everything macontrol removes shows up here. Items moved to the \(Here.trash) can be put back.", area, &canvas)
        }
        if let card = sideCard(&area, &canvas) {
            func bytes(_ isCounted: (JournalEntry) -> Bool) -> UInt64 { history.entries.filter(isCounted).reduce(0) { $0 + $1.allocated } }
            let inner = card.inset(3, 2), parts = [
                ("In the \(Here.trash)", history.inTrashBytes, Orbit.accent), ("Deleted permanently", bytes(\.isPermanent), Orbit.danger), ("Put back", bytes(\.restored), 0x6b727f),
            ]
            let ring = canvas.donut(parts.map { ($0.1, $0.2) }, in: Area(x: inner.x, y: inner.y, width: inner.width, height: min(13, inner.height - 5)), ground: Orbit.card)
            canvas.put(history.inTrashBytes.formattedBytes, centeredIn: inner, y: ring.middle, style: .bold)
            canvas.put("in the \(Here.trash)", centeredIn: inner, y: ring.middle + 1, style: .dim)
            for (index, part) in parts.enumerated() {
                canvas.put("●", x: inner.x, y: ring.end + 1 + index, style: TerminalStyle(foreground: part.2))
                canvas.put(part.0, x: inner.x + 2, y: ring.end + 1 + index, width: inner.width - 12)
                canvas.put(part.1.formattedBytes, endingAt: inner.right, y: ring.end + 1 + index, style: .dim)
            }
        }
        head("\(history.inTrashBytes.formattedBytes) in the \(Here.trash) from Macontrol", ["Space comes back when you empty the \(Here.trash) in \(Here.fileManager)."], &area, &canvas)
        var rows: [TerminalRow] = []
        let name = SidebarItem.history.rawValue, open = cursors[name] ?? history.batches.first?.id.uuidString
        for batch in history.batches {
            let id = batch.id.uuidString, isUndoing = history.undoing.contains(batch.id), size = batch.entries.reduce(0) { $0 + $1.allocated }.formattedBytes
            func undo() { Task { await history.undo(batch.id) } }
            let button: (words: String, press: () -> Void)? = batch.canUndo && !isUndoing ? (words: "Undo", press: { undo() }) : nil
            var card = [TerminalRow(text: ""), TerminalRow(
                id: id, text: batch.title, style: .bold, trailing: isUndoing ? "Putting back…" : size, trailingStyle: batch.canUndo ? .plain : .dim, button: button,
                url: batch.entries.first.map { URL(fileURLWithPath: $0.originalPath).deletingLastPathComponent() }
            )]
            card += TerminalRow.note("\(batch.date.formatted(date: .abbreviated, time: .shortened)) · \(batch.agent.map { "Proposed by \($0) · " } ?? "")\(batch.status)", indent: 0, width: area.width - 5)
            for problem in history.undoProblems[batch.id] ?? [] { card += TerminalRow.note("Not put back: \(problem)", indent: 0, style: .caution, width: area.width - 5) }
            if open == id {
                for entry in batch.entries {
                    let state = entry.restored ? "Put back  " : entry.leftInTrash != nil ? "Partly deleted  " : entry.isPermanent ? "Deleted permanently  " : ""
                    card.append(TerminalRow(text: entry.originalPath, trailing: state + entry.allocated.formattedBytes, trailingStyle: .dim, indent: 2))
                    if let reason = entry.reason { card += TerminalRow.note(reason, indent: 4, width: area.width - 5) }
                }
                for note in [batch.ownedBySystemNote, batch.restorePointNote].compactMap({ $0 }) { card += TerminalRow.note(note, indent: 2, width: area.width - 5) }
            }
            card.append(TerminalRow(text: ""))
            rows += card.map { row in
                var row = row
                row.group = id
                return row
            }
        }
        draw(rows, pane: name, in: area, on: &canvas)
    }

    // MARK: Agent

    private func agent(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let agent = model.agent, name = SidebarItem.agent.rawValue
        guard let session = agent.current else {
            if agent.sessions.isEmpty {
                return message("No plans yet", "When an agent such as Claude Code or Codex prepares a cleanup with mctl, it shows up here. Nothing it can't rebuild moves until you approve it.", area, &canvas)
            }
            head("Agent", [], &area, &canvas)
            let rows = agent.sessions.flatMap { session in
                [TerminalRow(text: "", group: session.id),
                 TerminalRow(id: session.id, text: session.title, style: .bold, trailing: AgentText.state(session), trailingStyle: session.state == .waiting ? .caution : .dim, group: session.id, opensOnClick: true, enter: { agent.open(session.id) }),
                 TerminalRow(text: "\(session.agent), \(session.updated.formatted(date: .abbreviated, time: .shortened))", style: .dim, group: session.id), TerminalRow(text: "", group: session.id)]
            }
            return draw(rows, pane: name, in: area, on: &canvas)
        }
        let forecast = SpaceForecast(session), problem = agent.problem ?? AgentText.footnote(session)
        if let card = sideCard(&area, &canvas) {
            let inner = card.inset(3, 2)
            var y = inner.y
            if let forecast {
                let used = forecast.capacity - forecast.freeBefore - forecast.planned
                let ring = canvas.donut([(used, 0x525863), (forecast.planned, Orbit.accent), (forecast.freeBefore, 0x33373f)], in: Area(x: inner.x, y: y, width: inner.width, height: min(13, inner.height - 13)), ground: Orbit.card)
                canvas.put(forecast.freeAfter.formattedBytes, centeredIn: inner, y: ring.middle, style: .bold)
                canvas.put("free after", centeredIn: inner, y: ring.middle + 1, style: .dim)
                y = ring.end + 1
                for (title, words, color) in [("Now", "\(forecast.freeBefore.formattedBytes) free", nil), (forecast.isDone ? "In the \(Here.trash)" : "This plan", forecast.planned.formattedBytes, Orbit.accent), ("After", "\(forecast.freeAfter.formattedBytes) at most", nil)] as [(String, String, UInt32?)] {
                    if let color { canvas.put("●", x: inner.x, y: y, style: TerminalStyle(foreground: color)) }
                    canvas.put(title, x: inner.x + 2, y: y, style: .dim)
                    canvas.put(words, endingAt: inner.right, y: y)
                    y += 1
                }
                y += 1
            }
            for (text, style) in [(AgentText.summary(session), TerminalStyle.bold), (problem, agent.problem == nil ? .dim : .caution)] {
                for line in TerminalCanvas.wrap(text, to: inner.width) where y < inner.bottom - 4 {
                    canvas.put(line, x: inner.x, y: y, style: style)
                    y += 1
                }
            }
            if agent.canDecide {
                let width = inner.width - 12
                button(width >= 17 ? "Move to \(Here.trash)…" : "Move…", "act", x: inner.x, y: inner.bottom - 3, width: width, height: 3, isMain: true, isEnabled: !session.chosen.isEmpty, on: &canvas) { [weak self] in self?.approving = session }
                button("Decline", "decline", x: inner.right - 11, y: inner.bottom - 3, width: 11, height: 3, on: &canvas) { agent.decline() }
            }
        } else {
            foot(AgentText.summary(session), problem, &area, &canvas)
        }
        let isNarrow = area.width == given.width
        head(session.title, ["Prepared by \(session.agent). \(AgentText.state(session))"] + (isNarrow ? forecast.map { ["Now \($0.freeBefore.formattedBytes) free. After: \($0.freeAfter.formattedBytes) at most."] } ?? [] : []), &area, &canvas)
        var rows: [TerminalRow] = []
        let isOpen = session.state == .waiting || session.state == .draft, width = area.width - 8
        for item in session.items {
            let mark: TerminalRow.Mark = switch item.status {
            case .inTrash: .trash
            case .notMoved: .unavailable
            case .pending: item.isBlocked ? .unavailable : item.checked ? .on : .off
            }
            var card = [TerminalRow(text: ""), TerminalRow(
                id: item.path, mark: mark, text: item.name, style: .bold, detail: [item.ruleTitle, item.url.displayPath].compactMap { $0 }.joined(separator: " · "), tag: item.safety, trailing: item.bytes.formattedBytes,
                url: item.url, space: { agent.setChecked(!item.checked, item) }, enter: { agent.setChecked(!item.checked, item) }
            )]
            if let note = item.message ?? (isOpen ? item.hold : nil) { card += TerminalRow.note(note, indent: 3, style: .caution, width: width) }
            for (title, text) in [("Why", item.card.why), ("Without it", item.card.effect), ("To undo", item.card.recovery)] {
                guard let text else { continue }
                for (line, words) in TerminalCanvas.wrap(text, to: max(10, width - 14)).enumerated() { card.append(TerminalRow(label: line == 0 ? title : "", text: words, indent: 3)) }
            }
            card.append(TerminalRow(text: ""))
            rows += card.map { row in
                var row = row
                row.group = item.path
                return row
            }
        }
        draw(rows, pane: name, in: area, on: &canvas)
    }
}

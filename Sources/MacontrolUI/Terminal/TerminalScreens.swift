import AgentKit
import Cleaner
import CoreGraphics
import Foundation
import MacontrolCore
import Safety
import Uninstaller

/// What each screen says. The words come from the same places as the window's.
extension TerminalUI {
    var keys: String {
        switch model.selection {
        case .overview: "Return open   h scan Home   d scan the startup disk"
        case .diskMap: "Return open   ← up   Space Discard Pile   m Move to Trash…" + (model.diskMap.spotlight == nil ? "" : "   Esc close the note")
        case .clean: "Space tick   a whole group   / filter   m Review and Clean…"
        case .uninstall: isInDetail ? "Space tick   ← apps   m Uninstall…" : "→ leftovers   / filter   f show   s sort   m Uninstall…"
        case .debloat: "Space tick   Return expand   m Remove…"
        case .history: "Return details   u undo"
        case .agent: model.agent.current == nil ? "Return open" : "Space tick   m Move to Trash…   d decline   l show on Disk Map   ← all plans"
        }
    }

    func drawScreen(_ area: Area, on canvas: inout TerminalCanvas) {
        switch model.selection {
        case .overview: overview(area, &canvas)
        case .diskMap: diskMap(area, &canvas)
        case .clean: clean(area, &canvas)
        case .uninstall: uninstall(area, &canvas)
        case .debloat: debloat(area, &canvas)
        case .history: history(area, &canvas)
        case .agent: agent(area, &canvas)
        }
    }

    private func head(_ title: String, _ lines: [String], _ area: inout Area, _ canvas: inout TerminalCanvas) {
        let top = area.cut(1)
        canvas.put(title, x: top.x + 1, y: top.y, width: top.width - 2, style: .bold)
        for line in lines.flatMap({ TerminalCanvas.wrap($0, to: top.width - 2) }) {
            let next = area.cut(1)
            canvas.put(line, x: next.x + 1, y: next.y, style: .dim)
        }
        _ = area.cut(1)
    }

    /// One or two lines at the bottom, above the keys.
    private func foot(_ title: String, _ note: String?, _ area: inout Area, _ canvas: inout TerminalCanvas) {
        let lines = note == nil ? 2 : 3
        guard area.height > lines else { return }
        area.height -= lines
        let y = area.y + area.height
        canvas.fill(x: area.x, y: y, width: area.width, "─", style: .dim)
        canvas.put(title, x: area.x + 1, y: y + 1, width: area.width - 2, style: .bold)
        if let note { canvas.put(note, x: area.x + 1, y: y + 2, width: area.width - 2, style: .dim) }
    }

    private func message(_ title: String, _ text: String, _ area: Area, _ canvas: inout TerminalCanvas) {
        canvas.put(title, x: area.x + 1, y: area.y, width: area.width - 2, style: .bold)
        for (line, words) in TerminalCanvas.wrap(text, to: min(area.width - 2, 70)).prefix(max(0, area.height - 1)).enumerated() {
            canvas.put(words, x: area.x + 1, y: area.y + 1 + line, style: .dim)
        }
    }

    /// Used, planned and free space on one line.
    private func bar(used: UInt64, planned: UInt64, capacity: UInt64, x: Int, y: Int, width: Int, on canvas: inout TerminalCanvas) {
        func cells(_ bytes: UInt64) -> Int { Int((Double(width) * Double(bytes) / Double(max(capacity, 1))).rounded()) }
        let usedCells = min(cells(used), width)
        let plannedCells = planned == 0 ? 0 : min(max(1, cells(planned)), width - usedCells)
        canvas.fill(x: x, y: y, width: width, "░", style: .dim)
        canvas.fill(x: x, y: y, width: usedCells, "█", style: TerminalStyle(foreground: .theme(8)))
        canvas.fill(x: x + usedCells, y: y, width: plannedCells, "█", style: TerminalStyle(foreground: .accent))
    }

    // MARK: Overview

    private func overview(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let summary = model.overview
        head("Overview", model.access.isLimited ? ["This terminal has no Full Disk Access, so some folders can't be read. Turn it on in System Settings > Privacy & Security."] : [], &area, &canvas)
        if let capacity = summary.capacity, let volume = model.volume {
            let box = area.cut(4)
            canvas.put(volume.name, x: box.x + 1, y: box.y, style: .bold)
            canvas.put("\(capacity.available.formattedBytes) available of \(capacity.total.formattedBytes)", endingAt: box.x + box.width - 1, y: box.y)
            let width = box.width - 2
            canvas.fill(x: box.x + 1, y: box.y + 1, width: width, "░", style: .dim)
            canvas.fill(x: box.x + 1, y: box.y + 1, width: Int(Double(width) * capacity.usedFraction), "█", style: TerminalStyle(foreground: .accent))
            if capacity.purgeable > 0 { canvas.put("macOS can free about \(capacity.purgeable.formattedBytes) more when it needs room. Not counted as available.", x: box.x + 1, y: box.y + 2, width: width, style: .dim) }
        }
        var rows: [TerminalRow] = [.header(summary.scannedRoot.map { "Largest in \($0)" } ?? "Largest items")]
        if model.isScanning {
            rows.append(TerminalRow(text: model.diskMap.progress.map { "\($0.filesVisited.formatted()) items, \($0.bytesVisited.formattedBytes)" } ?? "Scanning…", style: .dim))
        } else if summary.largest.isEmpty {
            rows.append(TerminalRow(id: "scan", text: "Scan Home", detail: "Scan to see what takes up space.", enter: { [model] in model.scan(.home) }))
        }
        for item in summary.largest {
            let bar = String(repeating: "▪", count: max(1, Int(item.share * 20)))
            rows.append(TerminalRow(id: "item-\(item.id)", text: item.name, detail: bar, trailing: item.bytes.formattedBytes, enter: { [model] in model.openInDiskMap(item) }))
        }
        rows += [.blank, .header("Clean")]
        if model.clean.isScanning {
            rows.append(TerminalRow(text: "Looking for junk…", style: .dim))
        } else if let safe = summary.safeToClean {
            rows.append(TerminalRow(id: "clean", text: "Review in Clean", detail: "safe to clean in \(safe.count == 1 ? "1 item" : "\(safe.count) items")", trailing: safe.bytes.formattedBytes,
                                    enter: { [model] in model.selection = .clean }))
        } else {
            rows.append(TerminalRow(id: "junk", text: "Find Junk", detail: "Caches, logs and build files that apps recreate on their own.", enter: { [model] in model.findJunk() }))
        }
        draw(rows, pane: SidebarItem.overview.rawValue, in: area, on: &canvas)
    }

    // MARK: Disk Map

    private func diskMap(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let map = model.diskMap
        if map.isScanning {
            head("Scanning…", [map.progress.map { "\($0.filesVisited.formatted()) items · \($0.bytesVisited.formattedBytes)" } ?? "", "x stops the scan."], &area, &canvas)
            return
        }
        guard let tree = map.tree else {
            head("Disk Map", [], &area, &canvas)
            message(map.scanError == nil ? "Nothing scanned yet" : "The scan stopped", map.scanError ?? "Scan to see what takes up space. h scans your home folder, d the startup disk.", area, &canvas)
            return
        }
        followMapSelection()
        let names = tree.path(to: map.focus).map(tree.name(of:))
        head(names.joined(separator: " › "), ["\(tree.allocatedSize(of: map.focus).formattedBytes) · \(DiskMapText.itemCount(tree.fileCount(of: map.focus)))"], &area, &canvas)
        if let spotlight = map.spotlight {
            for line in [spotlight.url.displayPath] + TerminalCanvas.wrap(spotlight.note, to: area.width - 4).prefix(4) {
                let next = area.cut(1)
                canvas.fill(x: next.x, y: next.y, width: next.width, style: .selected)
                canvas.put(line, x: next.x + 2, y: next.y, width: next.width - 4, style: .selected, middle: true)
            }
            _ = area.cut(1)
        }
        if !map.pile.items.isEmpty || map.stagingMessage != nil {
            let pile = map.pile.items.isEmpty ? "" : "Discard Pile: \(DiskMapText.itemCount(map.pile.items.count)), \(DiskMapText.size(map.pile.totalBytes, isLowerBound: map.pile.isIncomplete))"
            foot(pile, map.stagingMessage, &area, &canvas)
        }
        let listWidth = min(max(34, area.width * 2 / 5), 56)
        let mapArea = Area(x: area.x, y: area.y, width: area.width - listWidth - 1, height: area.height)
        setMapSize(columns: mapArea.width, rows: mapArea.height)
        treemap(mapArea, tree, &canvas)
        draw(mapRows(tree), pane: SidebarItem.diskMap.rawValue, in: Area(x: area.x + area.width - listWidth, y: area.y, width: listWidth, height: area.height), on: &canvas)
    }

    private func mapRows(_ tree: ScanTree) -> [TerminalRow] {
        let map = model.diskMap
        return map.listRows.map { row in
            let size = row.bytes.formattedBytes
            switch row.kind {
            case .node(let node):
                let flags = tree.flags(of: node)
                let note = flags.isDisjoint(with: [.unreadable, .incomplete]) ? "" : "not fully scanned"
                return TerminalRow(
                    id: String(row.id), mark: map.pile.contains(node) ? .on : .none, text: tree.name(of: node) + (tree.isExpandable(node) ? "/" : ""),
                    detail: note, trailing: size, url: tree.url(of: node),
                    space: { map.pile.contains(node) ? map.unstage(node) : map.stage(node) }, enter: { map.open(.node(node)) }
                )
            case .smallerItems(let members):
                return TerminalRow(id: String(row.id), text: DiskMapText.smallerItems(members.count), style: .dim, trailing: size, enter: { map.showsAllSmallerItems = true })
            case .more(let count):
                return TerminalRow(id: String(row.id), text: "\(count.formatted()) more", style: .dim, trailing: size, enter: { map.showMoreRows() })
            case .folderEntries: return TerminalRow(text: "Folder entries", style: .dim, trailing: size)
            case .inTrash(let item): return TerminalRow(mark: .trash, text: item.name, style: .dim, detail: "In Trash", trailing: size)
            }
        }
    }

    private func treemap(_ area: Area, _ tree: ScanTree, _ canvas: inout TerminalCanvas) {
        guard let layout = model.diskMap.layout, layout.key.focus == model.diskMap.focus else { return }
        let spotlight = model.diskMap.spotlight?.node
        var lit: Set<Int> = []
        if let spotlight, let first = layout.elements.firstIndex(where: { $0.node == spotlight || $0.holds(spotlight) }) {
            var queue = [first]
            while let index = queue.popLast() {
                lit.insert(index)
                queue += layout.elements[index].children
            }
        }
        for (index, element) in layout.elements.enumerated() {
            guard case .tile(let rect) = element.shape else { continue }
            // Shared edges round to the same cell, so tiles neither overlap nor leave gaps.
            let left = Int((rect.minX / 8).rounded()), right = min(Int((rect.maxX / 8).rounded()), area.width)
            let top = Int((rect.minY / 16).rounded()), bottom = min(Int((rect.maxY / 16).rounded()), area.height)
            guard right > left, bottom > top else { continue }
            var color = MapPalette.rgb(branch: element.branch, depth: element.depth, dark: true)
            if spotlight != nil, !lit.contains(index) { color = MapPalette.RGB(58, 58, 60) }
            let ink: TerminalColor = color.prefersDarkText ? .rgb(0, 0, 0) : .white
            let isSelected = element.item == model.diskMap.selection
            let edge = TerminalStyle(foreground: .rgb(30, 30, 32), background: TerminalColor(color))
            let body = TerminalStyle(foreground: ink, background: TerminalColor(color), isBold: isSelected)
            canvas.fill(x: area.x + left, y: area.y + top, width: right - left, height: bottom - top, style: body)
            // A dark hairline on two sides tells neighbours of one colour apart.
            canvas.fill(x: area.x + left, y: area.y + top, width: right - left, "▔", style: edge)
            canvas.fill(x: area.x + left, y: area.y + top, width: 1, height: bottom - top, "▏", style: edge)
            let name = element.node.map(tree.name(of:)) ?? "…"
            if right - left >= 5 { canvas.put((isSelected ? "▸" : "") + name, x: area.x + left + 1, y: area.y + top, width: right - left - 1, style: body) }
        }
    }

    // MARK: Clean

    private func clean(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let clean = model.clean
        head(clean.headline, [clean.subheadline] + (isFiltering || !clean.query.isEmpty ? ["Filter: \(clean.query)\(isFiltering ? "▏" : "")"] : []), &area, &canvas)
        if !clean.items.isEmpty || !clean.inTrash.isEmpty { foot(clean.selectionSummary, clean.footnote, &area, &canvas) }
        var rows: [TerminalRow] = []
        if !clean.inTrash.isEmpty {
            rows.append(.header("In Trash", trailing: clean.inTrashBytes.formattedBytes))
            rows += clean.inTrash.map { TerminalRow(mark: .trash, text: $0.name, style: .dim, trailing: $0.measurement.allocated.formattedBytes) }
            rows.append(.blank)
        }
        for group in clean.groups {
            rows.append(.header("\(group.category.title), \(group.items.count == 1 ? "1 item" : "\(group.items.count) items")", trailing: group.allocated.formattedBytes))
            for item in group.items {
                let size = (item.measurement.isIncomplete ? "≥ " : "") + item.measurement.allocated.formattedBytes
                rows.append(TerminalRow(
                    id: item.url.path, mark: !item.canClean ? .unavailable : clean.isChecked(item) ? .on : .off, text: item.name, detail: item.url.displayPath,
                    trailing: "\(item.rule.safety.title)  \(String(repeating: " ", count: max(0, 9 - size.count)))\(size)", trailingStyle: Self.style(item.rule.safety), url: item.url,
                    space: { clean.toggle([item.url]) }
                ))
                if cursors[SidebarItem.clean.rawValue] == item.url.path { rows += TerminalRow.note("\(item.rule.title): \(item.rule.note)", indent: 5, width: area.width - 3) }
                if let reason = item.skipReason {
                    rows += TerminalRow.note("Skipped: \(reason)", indent: 5, style: .caution, width: area.width - 3)
                } else if let caution = item.caution {
                    rows += TerminalRow.note(caution, indent: 5, width: area.width - 3)
                }
            }
            rows.append(.blank)
        }
        if rows.isEmpty {
            clean.isScanning ? message("Looking through caches, logs and build data…", "", area, &canvas)
                : !clean.query.isEmpty ? message("No results for “\(clean.query)”", "", area, &canvas)
                : message(clean.hasScanned ? "Your Mac is tidy" : "Nothing scanned yet", clean.hasScanned ? "No caches, logs or build data were found." : "r scans to see what can be cleaned.", area, &canvas)
        }
        draw(rows, pane: SidebarItem.clean.rawValue, in: area, on: &canvas)
    }

    private static func style(_ safety: SafetyLevel) -> TerminalStyle {
        switch safety {
        case .safe: TerminalStyle(foreground: .success)
        case .review: .caution
        case .manual: .dim
        }
    }

    // MARK: Uninstall

    private func uninstall(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let model = model.uninstall
        head("Uninstall", ["Show: \(model.filter.title) \(model.count(model.filter)) · Sort: \(model.sort.title)"
            + (isFiltering || !model.query.isEmpty ? " · Filter: \(model.query)\(isFiltering ? "▏" : "")" : "")], &area, &canvas)
        let listWidth = min(max(26, area.width / 3), 44)
        var apps: [TerminalRow] = []
        for section in model.sections {
            apps.append(.header(section.kind.sectionTitle, trailing: "\(section.apps.count)"))
            for app in section.apps {
                let trailing = model.sort.usesDate ? app.dateAdded?.formatted(date: .abbreviated, time: .omitted) : model.sizes[app.url]?.formattedBytes
                apps.append(TerminalRow(id: app.url.path, text: app.name, trailing: trailing ?? "–", trailingStyle: .dim, url: app.url,
                                        enter: { [weak self] in model.selectedApp = app.url; self?.isInDetail = true }))
            }
        }
        // The selection can also come from a spotlight or the search.
        if let selected = model.selectedApp { cursors[SidebarItem.uninstall.rawValue] = selected.path }
        let listArea = Area(x: area.x, y: area.y, width: listWidth, height: area.height)
        if apps.isEmpty { message(model.hasLoadedApps ? (model.appsError == nil ? model.filter.emptyTitle : "Couldn't list your apps") : "Finding apps…", model.appsError ?? "", listArea, &canvas) }
        draw(apps, pane: SidebarItem.uninstall.rawValue, in: listArea, on: &canvas)
        canvas.fill(x: area.x + listWidth, y: area.y, width: 1, height: area.height, "│", style: .dim)

        var detail = Area(x: area.x + listWidth + 2, y: area.y, width: area.width - listWidth - 2, height: area.height)
        guard let app = model.selected else { return message("Select an app", "See its size and everything it left behind before you remove it.", detail, &canvas) }
        let plan = model.plan?.app.id == app.id ? model.plan : nil
        var notes: [String] = []
        if let note = model.agentNote, note.app == app.url { notes.append(note.text) }
        if let blocker = plan?.blocker { notes.append(blocker) }
        notes += plan?.notes ?? []
        head("\(app.name)  \(app.version.map { "Version \($0)" } ?? "")  \(model.sizes[app.url]?.formattedBytes ?? "")", notes, &detail, &canvas)
        if app.kind == .builtIn { return message("Nothing to remove", "macOS keeps its own apps on a protected volume. You can hide \(app.name) from the Dock instead.", detail, &canvas) }
        guard let plan else {
            return message(model.planError == nil ? "Looking for what \(app.name) left behind…" : "Couldn't look for leftovers", model.planError ?? "", detail, &canvas)
        }
        if model.canUninstall {
            let chosen = model.chosenLeftovers
            let total = chosen.reduce(plan.appMeasurement.allocated) { $0 + $1.measurement.allocated }
            foot(chosen.isEmpty ? "\(app.name) only" : "\(app.name) and \(chosen.count == 1 ? "1 item" : "\(chosen.count) items")", "\(total.formattedBytes) on disk, moved to the Trash", &detail, &canvas)
        }
        var rows: [TerminalRow] = plan.leftovers.isEmpty ? [TerminalRow(text: "No leftovers found. Only the app itself will move.", style: .dim)] : []
        for evidence in LeftoverEvidence.sections(of: plan.leftovers) {
            rows.append(.header(evidence.title))
            rows += TerminalRow.note(evidence.explanation, indent: 0, width: detail.width - 3)
            for leftover in plan.leftovers where leftover.evidence == evidence {
                rows.append(TerminalRow(
                    id: leftover.url.path, mark: !model.canUninstall || !model.canChoose(leftover) ? .unavailable : model.isChosen(leftover) ? .on : .off,
                    text: leftover.url.lastPathComponent, detail: leftover.url.deletingLastPathComponent().displayPath, trailing: leftover.measurement.allocated.formattedBytes,
                    url: leftover.url, space: { model.toggle([leftover.url]) }
                ))
                let note = [leftover.needsAdministrator ? "Owned by the system: remove it in the app" : nil, model.note(for: leftover)].compactMap { $0 }.joined(separator: ". ")
                if !note.isEmpty { rows += TerminalRow.note(note, indent: 5, style: .caution, width: detail.width - 3) }
            }
            rows.append(.blank)
        }
        draw(rows, pane: "uninstall-detail", in: detail, on: &canvas)
    }

    // MARK: Debloat

    private func debloat(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let model = model.debloat
        head("Debloat", ["Removes Apple's App Store apps and what they install. macOS's built-in apps are locked by macOS.", model.headline], &area, &canvas)
        if !model.hasLoadedApps { return message("Finding Apple's apps…", "", area, &canvas) }
        if let error = model.loadError { return message("Couldn't list your apps", error, area, &canvas) }
        foot(model.footerText, nil, &area, &canvas)
        var rows: [TerminalRow] = []
        for (title, apps) in [("Apple apps you can remove", model.apps), ("Installers", model.installers)] where !apps.isEmpty {
            rows.append(.header(title))
            for row in apps { rows += block(row, model, width: area.width - 3) }
            rows.append(.blank)
        }
        if !model.locked.isEmpty {
            rows.append(.header("Part of macOS (locked)", trailing: model.locked.reduce(0) { $0 + (model.lockedSizes[$1.url] ?? 0) }.formattedBytes))
            rows += model.locked.map { TerminalRow(id: $0.url.path, mark: .unavailable, text: $0.name, style: .dim, detail: "Locked by macOS", trailing: model.lockedSizes[$0.url]?.formattedBytes ?? "–", url: $0.url) }
        }
        draw(rows, pane: SidebarItem.debloat.rawValue, in: area, on: &canvas)
    }

    private func block(_ row: DebloatApp, _ model: DebloatModel, width: Int) -> [TerminalRow] {
        let isTicked = model.isTicked(row), isOpen = model.expanded.contains(row.id)
        let size = row.plan == nil ? (row.failure == nil ? "Measuring…" : "–")
            : isTicked ? "\(model.selectedBytes(row).formattedBytes) selected of \(row.total.formattedBytes)" : "\(row.total.formattedBytes) on disk"
        var rows = [TerminalRow(
            id: row.id.path, mark: !model.canTick(row) ? .unavailable : isTicked ? .on : .off, text: "\(isOpen ? "▾" : "▸") \(row.app.name)", trailing: size, url: row.app.url,
            space: { model.setTicked(!isTicked, row) }, enter: { if isOpen { model.expanded.remove(row.id) } else { model.expanded.insert(row.id) } }
        )]
        if let reason = row.failure ?? row.plan?.blocker { rows += TerminalRow.note(reason, indent: 5, width: width) }
        guard isOpen, let plan = row.plan else { return rows }
        for leftover in plan.leftovers {
            let isChosen = isTicked && model.isChosen(leftover, of: row)
            rows.append(TerminalRow(
                id: row.id.path + "\n" + leftover.url.path, mark: !isTicked || !model.canChoose(leftover) ? .unavailable : isChosen ? .on : .off,
                text: leftover.url.lastPathComponent, detail: leftover.url.deletingLastPathComponent().displayPath, trailing: leftover.measurement.allocated.formattedBytes, indent: 4,
                url: leftover.url, space: { if isTicked { model.setChosen(!isChosen, leftover, of: row) } }
            ))
            let note = [leftover.needsAdministrator ? "Owned by the system: remove it in the app" : nil, model.note(for: leftover, of: row)].compactMap { $0 }.joined(separator: ". ")
            if !note.isEmpty { rows += TerminalRow.note(note, indent: 9, style: .caution, width: width) }
        }
        if !row.runtimes.isEmpty {
            let isChosen = isTicked && model.runtimesChosen(row)
            rows.append(TerminalRow(
                id: row.id.path + "\nruntimes", mark: !isTicked ? .unavailable : isChosen ? .on : .off, text: "Simulator runtimes (\(row.runtimes.map(\.name).joined(separator: ", ")))",
                trailing: row.runtimeBytes.formattedBytes, indent: 4, space: { if isTicked { model.setRuntimesChosen(!isChosen, row) } }
            ))
            let note = ["Deleted by Xcode's tool, not moved to the Trash.", DebloatModel.runtimeNote, model.runtimeNote(row).map { $0 + "." }].compactMap { $0 }.joined(separator: " ")
            rows += TerminalRow.note(note, indent: 9, style: .caution, width: width)
        }
        for note in plan.notes { rows += TerminalRow.note(note, indent: 5, width: width) }
        return rows
    }

    // MARK: History

    private func history(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let history = model.history
        guard !history.entries.isEmpty else {
            head("History", [], &area, &canvas)
            return message("Nothing removed yet", "Everything macontrol removes shows up here. Items moved to the Trash can be put back.", area, &canvas)
        }
        head("\(history.inTrashBytes.formattedBytes) in the Trash from Macontrol", ["Space comes back when you empty the Trash in Finder."], &area, &canvas)
        var rows: [TerminalRow] = []
        let name = SidebarItem.history.rawValue
        let open = cursors[name] ?? history.batches.first?.id.uuidString
        for batch in history.batches {
            let isUndoing = history.undoing.contains(batch.id)
            rows.append(TerminalRow(
                id: batch.id.uuidString, text: batch.title, style: .bold, trailing: isUndoing ? "Putting back…" : batch.canUndo ? "u Undo" : "",
                url: batch.entries.first.map { URL(fileURLWithPath: $0.originalPath).deletingLastPathComponent() }
            ))
            rows += TerminalRow.note("\(batch.date.formatted(date: .abbreviated, time: .shortened)) · \(batch.agent.map { "Proposed by \($0) · " } ?? "")\(batch.status)", indent: 2, width: area.width - 3)
            for problem in history.undoProblems[batch.id] ?? [] { rows += TerminalRow.note("Not put back: \(problem)", indent: 2, style: .caution, width: area.width - 3) }
            if open == batch.id.uuidString {
                for entry in batch.entries {
                    let state = entry.restored ? "Put back  " : entry.leftInTrash != nil ? "Partly deleted  " : entry.isPermanent ? "Deleted permanently  " : ""
                    rows.append(TerminalRow(text: entry.originalPath, trailing: state + entry.allocated.formattedBytes, indent: 2))
                    if let reason = entry.reason { rows += TerminalRow.note(reason, indent: 4, width: area.width - 3) }
                }
                for note in [batch.ownedBySystemNote, batch.restorePointNote].compactMap({ $0 }) { rows += TerminalRow.note(note, indent: 2, width: area.width - 3) }
            }
            rows.append(.blank)
        }
        draw(rows, pane: name, in: area, on: &canvas)
    }

    // MARK: Agent

    private func agent(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let agent = model.agent
        let name = SidebarItem.agent.rawValue
        guard let session = agent.current else {
            head("Agent", [], &area, &canvas)
            if agent.sessions.isEmpty {
                return message("No plans yet", "When an agent such as Claude Code or Codex prepares a cleanup with mctl, it shows up here. Nothing it can't rebuild moves until you approve it.", area, &canvas)
            }
            let rows = agent.sessions.flatMap { session in
                [TerminalRow(id: session.id, text: session.title, style: .bold, trailing: AgentText.state(session), trailingStyle: session.state == .waiting ? .caution : .dim, enter: { agent.open(session.id) }),
                 TerminalRow(text: "\(session.agent), \(session.updated.formatted(date: .abbreviated, time: .shortened))", style: .dim, indent: 2), .blank]
            }
            return draw(rows, pane: name, in: area, on: &canvas)
        }
        head(session.title, ["Prepared by \(session.agent). \(AgentText.state(session))"], &area, &canvas)
        if let forecast = SpaceForecast(session) {
            let box = area.cut(3)
            let width = max(10, box.width - 46)
            let used = forecast.capacity - forecast.freeBefore - forecast.planned
            for (line, title) in ["Now", "After"].enumerated() {
                let planned = line == 0 ? forecast.planned : 0
                canvas.put(title, x: box.x + 1, y: box.y + line, style: .bold)
                bar(used: used, planned: planned, capacity: forecast.capacity, x: box.x + 7, y: box.y + line, width: width, on: &canvas)
                let free = line == 0 ? forecast.freeBefore : forecast.freeAfter
                canvas.put("\(free.formattedBytes) free\(line == 0 ? ", \(planned.formattedBytes) \(forecast.isDone ? "in the Trash" : "in this plan")" : " at most")", x: box.x + 8 + width, y: box.y + line, width: 37)
            }
        }
        foot(AgentText.summary(session), agent.problem ?? AgentText.footnote(session), &area, &canvas)
        var rows: [TerminalRow] = []
        let isOpen = session.state == .waiting || session.state == .draft
        for item in session.items {
            let mark: TerminalRow.Mark = switch item.status {
            case .inTrash: .trash
            case .notMoved: .unavailable
            case .pending: item.isBlocked ? .unavailable : item.checked ? .on : .off
            }
            rows.append(TerminalRow(
                id: item.path, mark: mark, text: item.name, style: .bold, detail: item.ruleTitle ?? "", trailing: "\(item.safety.title)  \(item.bytes.formattedBytes)", trailingStyle: Self.style(item.safety),
                url: item.url, space: { agent.setChecked(!item.checked, item) }
            ))
            let width = area.width - 3
            rows.append(TerminalRow(text: item.url.displayPath, style: .dim, indent: 4))
            if let note = item.message ?? (isOpen ? item.hold : nil) { rows += TerminalRow.note(note, indent: 4, style: .caution, width: width) }
            for (title, text) in [("Why", item.card.why), ("Without it", item.card.effect), ("To undo", item.card.recovery)] {
                guard let text else { continue }
                for (line, words) in TerminalCanvas.wrap(text, to: max(10, width - 16)).enumerated() {
                    rows.append(TerminalRow(text: (line == 0 ? title : "").padding(toLength: 12, withPad: " ", startingAt: 0) + words, indent: 4))
                }
            }
            rows.append(.blank)
        }
        draw(rows, pane: name, in: area, on: &canvas)
    }

    // MARK: Confirmations

    /// The question or result on top of the screen, whichever model has one open.
    var dialog: TerminalDialog? {
        if let approving { return dialog(for: approving) }
        if let review = model.clean.review { return dialog(for: review) }
        if let confirmation = model.uninstall.confirmation { return dialog(for: confirmation) }
        if let confirmation = model.debloat.confirmation { return dialog(for: confirmation) }
        if let review = model.diskMap.review { return dialog(for: review) }
        return nil
    }

    private static func title(_ count: Int) -> String { count == 1 ? "Move 1 item to the Trash?" : "Move \(count) items to the Trash?" }

    private static func row(_ url: URL, _ bytes: UInt64) -> TerminalRow {
        TerminalRow(text: url.displayPath, trailing: bytes.formattedBytes)
    }

    private static func rows(_ items: [TrashSheetRow], report: TrashReport?, notMoved: [URL: String]) -> [TerminalRow] {
        let outcomes = Dictionary((report?.outcomes ?? []).map { ($0.url.path, $0) }, uniquingKeysWith: { first, _ in first })
        return items.flatMap { item -> [TerminalRow] in
            var rows = [row(item.url, item.bytes)]
            if report != nil, let reason = notMoved[item.url] {
                rows += TerminalRow.note("Not moved: \(reason)", indent: 2, style: .caution, width: 72)
            } else if let outcome = outcomes[item.url.path] {
                rows += TerminalRow.note(outcome.words, indent: 2, style: outcome.isRemoved ? TerminalStyle(foreground: .success) : .caution, width: 72)
            }
            return rows
        }
    }

    private func dialog(for session: AgentSession) -> TerminalDialog {
        let agent = model.agent
        return TerminalDialog(
            title: Self.title(session.chosen.count),
            lines: ["\(session.agent) prepared this. \(session.chosenBytes.formattedBytes) on disk. Put them back from History until you empty the Trash, which is when the space is freed."],
            rows: session.chosen.map { Self.row($0.url, $0.bytes) }, confirm: "Move to Trash",
            onConfirm: { [weak self] in
                self?.approving = nil
                Task { await agent.approve(seen: session.revision) }
            },
            onClose: { [weak self] in self?.approving = nil }
        )
    }

    private func dialog(for review: CleanReview) -> TerminalDialog {
        let clean = model.clean
        let rows = review.items.map { TrashSheetRow(url: $0.url, bytes: $0.measurement.allocated) }
        return TerminalDialog(
            title: review.report == nil ? Self.title(review.items.count) : "Done", lines: [review.report == nil ? clean.reviewMessage : "Empty the Trash in Finder to free the space."],
            warning: review.report == nil ? review.warning : nil, rows: Self.rows(rows, report: review.report, notMoved: review.notMoved),
            confirm: review.report == nil ? "Move to Trash" : nil, isWorking: review.isWorking,
            onConfirm: { Task { await clean.confirmReview() } }, onClose: { clean.review = nil }
        )
    }

    private func dialog(for confirmation: UninstallConfirmation) -> TerminalDialog {
        let uninstall = model.uninstall
        let name = confirmation.plan.app.name, count = confirmation.leftovers.count
        let isOver = confirmation.report != nil || confirmation.errorMessage != nil
        return TerminalDialog(
            title: isOver ? (confirmation.errorMessage == nil ? "Done" : "\(name) was not uninstalled") : "Uninstall \(name)?",
            lines: [confirmation.errorMessage ?? (isOver ? "Empty the Trash in Finder to free the space."
                : (count == 0 ? "\(name) moves to the Trash." : "\(name) and \(count == 1 ? "1 item" : "\(count) items") it left behind move to the Trash.")
                    + " Put them back from History until you empty the Trash, which is when the space is freed.")] + confirmation.notes,
            warning: !isOver && confirmation.appIsRunning ? "\(name) is open. It will be asked to quit first, so save your work." : nil,
            rows: Self.rows(confirmation.rows, report: confirmation.report, notMoved: [:]), confirm: isOver ? nil : "Uninstall", isWorking: confirmation.isWorking,
            onConfirm: { Task { await uninstall.confirmUninstall() } }, onClose: { uninstall.confirmation = nil }
        )
    }

    private func dialog(for confirmation: DebloatConfirmation) -> TerminalDialog {
        let debloat = model.debloat
        let isOver = confirmation.report != nil
        return TerminalDialog(
            title: isOver ? "Done" : Self.title(confirmation.rows.count), lines: [confirmation.message, isOver ? nil : confirmation.summary].compactMap { $0 } + confirmation.notes,
            warning: confirmation.showsResetCommand ? "To fix git and clang afterwards: \(DebloatModel.resetCommand)" : nil,
            rows: Self.rows(confirmation.rows, report: confirmation.report, notMoved: confirmation.notMoved), confirm: isOver ? nil : "Move to Trash", isWorking: confirmation.isWorking,
            onConfirm: { Task { await debloat.confirm() } }, onClose: { debloat.confirmation = nil }
        )
    }

    private func dialog(for review: ReviewState) -> TerminalDialog {
        let map = model.diskMap
        if case .done(let outcomes) = review.phase {
            let moved = outcomes.count { $0.status == .inTrash }
            return TerminalDialog(
                title: moved == 0 ? "Nothing was moved" : "Moved \(DiskMapText.itemCount(moved)) to the Trash", lines: ["Put them back from History until you empty the Trash."],
                rows: outcomes.flatMap { outcome -> [TerminalRow] in
                    let row = TerminalRow(text: outcome.name, trailing: outcome.bytes.formattedBytes)
                    if case .notMoved(let words) = outcome.status { return [row] + TerminalRow.note(words, indent: 2, style: .caution, width: 72) }
                    return [row]
                }, onClose: { map.review = nil }
            )
        }
        let frees: String = switch review.estimate {
        case .measuring: "Measuring what this frees…"
        case .measured(let estimate): "Frees \(review.isIncomplete ? "at least" : "about") \(estimate.freesNow.formattedBytes) once you empty the Trash."
        case .unavailable: "\(DiskMapText.size(review.totalBytes, isLowerBound: review.isIncomplete)) on disk; how much of it is shared could not be measured."
        }
        let cloud = review.cloudItemCount
        let option = TerminalDialog.Option(key: "c", words: "\(review.cloudConfirmed ? "[x]" : "[ ]") Remove from iCloud Drive on every device") {
            map.review?.cloudConfirmed.toggle()
        }
        return TerminalDialog(
            title: Self.title(review.items.count), lines: ["Put them back from History until you empty the Trash.", frees],
            warning: cloud == 0 ? nil : "\(DiskMapText.itemCount(cloud)) in iCloud Drive: they go from every device.", rows: review.items.map { Self.row($0.url, $0.bytes) },
            confirm: review.canConfirm || review.phase == .moving ? "Move to Trash" : nil, isWorking: review.phase == .moving,
            option: cloud == 0 ? nil : option,
            onConfirm: { Task { await map.confirmReview() } }, onClose: { map.review = nil }
        )
    }
}

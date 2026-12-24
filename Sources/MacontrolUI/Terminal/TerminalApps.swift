import Foundation
import MacontrolCore
import Safety
import Uninstaller

/// The two screens about apps, Uninstall and Debloat, with their keys and questions. They work from macOS app bundles,
/// so Windows has neither (`TerminalApps+Windows.swift`).
extension TerminalUI {
    var appKeys: [(String, String, TerminalKey)] {
        func key(_ character: Character, _ words: String) -> (String, String, TerminalKey) { (String(character), words, .character(character)) }
        let space = ("Space", "Tick", TerminalKey.character(" "))
        if model.selection == .debloat { return [space, ("Return", "Expand", .enter), key("m", "Remove…")] }
        return isInDetail ? [space, ("←", "Apps", .left), key("m", "Uninstall…")]
            : [("→", "Leftovers", .right), key("/", "Filter"), key("f", "Show"), key("s", "Sort"), key("m", "Uninstall…")]
    }

    var appDialog: TerminalDialog? {
        if let confirmation = model.uninstall.confirmation { return dialog(for: confirmation) }
        if let confirmation = model.debloat.confirmation { return dialog(for: confirmation) }
        return nil
    }

    func loadApps(again: Bool) async {
        if model.selection == .debloat { return await again ? model.debloat.rescan() : model.debloat.load() }
        if again { return await model.uninstall.rescan() }
        await model.uninstall.loadApps()
        await model.uninstall.measureAll()
    }

    /// What the chosen app left behind, looked up once per app.
    func loadPlanIfNeeded() {
        guard planTask?.app != model.uninstall.selectedApp else { return }
        planTask?.task.cancel()
        planTask = (model.uninstall.selectedApp, Task { await model.uninstall.loadPlan() })
    }

    func selectApp(_ url: URL?) { model.uninstall.selectedApp = url }

    func editAppFilter(_ change: (inout String) -> Void) { change(&model.uninstall.query) }

    func pressInApps(_ key: TerminalKey) {
        switch (model.selection, key) {
        case (.uninstall, .character("/")): isFiltering = true
        case (.uninstall, .right), (.uninstall, .tab): isInDetail = model.uninstall.selected != nil
        case (.uninstall, .left), (.uninstall, .backTab), (.uninstall, .escape): isInDetail = false
        case (.uninstall, .character("f")): model.uninstall.filter = next(model.uninstall.filter)
        case (.uninstall, .character("s")): model.uninstall.sort = next(model.uninstall.sort)
        case (.uninstall, .character("m")): model.uninstall.beginUninstall()
        case (.debloat, .character("m")): model.debloat.beginRemove()
        default: break
        }
    }

    func drawApps(_ area: Area, _ canvas: inout TerminalCanvas) {
        if model.selection == .debloat { debloat(area, &canvas) } else { uninstall(area, &canvas) }
    }

    // MARK: Uninstall

    private func uninstall(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let model = model.uninstall
        let width = min(max(area.width * 42 / 100, 26), 60), card = Area(x: area.x + width + 1, y: area.y, width: area.width - width - 1, height: area.height)
        area.width = width
        head("Uninstall", ["Show: \(model.filter.title) \(model.count(model.filter)) · Sort: \(model.sort.title)"] + filterLine(model.query), &area, &canvas)
        var apps: [TerminalRow] = []
        for section in model.sections {
            if !apps.isEmpty { apps.append(.blank) }
            apps.append(.header(section.kind.sectionTitle, trailing: "\(section.apps.count)"))
            for app in section.apps {
                let trailing = model.sort.usesDate ? app.dateAdded?.formatted(date: .abbreviated, time: .omitted) : model.sizes[app.url]?.formattedBytes
                apps.append(TerminalRow(id: app.url.path, text: app.name, detail: app.version.map { "Version \($0)" } ?? "", trailing: trailing ?? "–", trailingStyle: .dim, url: app.url,
                                        enter: { [weak self] in model.selectedApp = app.url; self?.isInDetail = true }))
            }
        }
        // The selection can also come from a spotlight or the search.
        if let selected = model.selectedApp { cursors[SidebarItem.uninstall.rawValue] = selected.path }
        if apps.isEmpty { message(model.hasLoadedApps ? (model.appsError == nil ? model.filter.emptyTitle : "Couldn't list your apps") : "Finding apps…", model.appsError ?? "", area, &canvas) }
        draw(apps, pane: SidebarItem.uninstall.rawValue, in: area, on: &canvas)

        canvas.card(card, Orbit.card)
        var detail = card.inset(2, 1)
        guard let app = model.selected else { return message("Select an app", "See its size and everything it left behind before you remove it.", detail, &canvas) }
        let plan = model.plan?.app.id == app.id ? model.plan : nil
        var notes: [String] = []
        if let note = model.agentNote, note.app == app.url { notes.append(note.text) }
        if let blocker = plan?.blocker { notes.append(blocker) }
        notes += plan?.notes ?? []
        let title = detail.cut(1), chosen = model.chosenLeftovers, total = (plan?.appMeasurement.allocated ?? 0) + chosen.reduce(0) { $0 + $1.measurement.allocated }
        let taken = canvas.put(app.name, x: title.x + 1, y: title.y, width: title.width - 2, style: .bold)
        canvas.put(app.version ?? "", x: title.x + 2 + taken, y: title.y, width: title.width - taken - 3, style: .dim)
        if app.kind == .builtIn { return message("Nothing to remove", "\(Here.system) keeps its own apps on a protected volume. You can hide \(app.name) from the Dock instead.", detail, &canvas) }
        guard let plan else {
            return message(model.planError == nil ? "Looking for what \(app.name) left behind…" : "Couldn't look for leftovers", model.planError ?? "", detail, &canvas)
        }
        let words = chosen.isEmpty ? "only the app" : "with \(chosen.count == 1 ? "1 item" : "\(chosen.count) items") it left behind"
        if detail.height >= 24 {
            _ = detail.cut(1)
            canvas.size(total.formattedBytes, words, x: detail.x + 1, y: detail.y, width: detail.width - 2)
            _ = detail.cut(4)
        } else {
            let line = detail.cut(2)
            canvas.put("\(total.formattedBytes), \(words)", x: line.x + 1, y: line.y, width: line.width - 2, style: .dim)
        }
        for line in notes.flatMap({ TerminalCanvas.wrap($0, to: detail.width - 2) }).prefix(detail.height / 3) {
            let next = detail.cut(1)
            canvas.put(line, x: next.x + 1, y: next.y, style: .caution)
        }
        if !notes.isEmpty { _ = detail.cut(1) }
        if model.canUninstall {
            let isTall = detail.height >= 16, foot = detail.cutBottom(isTall ? 4 : 2)
            button("Uninstall…", "act", x: foot.x + 1, y: foot.y + 1, width: isTall ? 20 : nil, height: isTall ? 3 : 1, isMain: true, on: &canvas) { model.beginUninstall() }
        }
        var rows: [TerminalRow] = plan.leftovers.isEmpty ? [TerminalRow(text: "No leftovers found. Only the app itself will move.", style: .dim)] : []
        for evidence in LeftoverEvidence.sections(of: plan.leftovers) {
            rows.append(.header(evidence.title))
            rows += TerminalRow.note(evidence.explanation, indent: 0, width: detail.width - 5)
            for leftover in plan.leftovers where leftover.evidence == evidence {
                rows.append(TerminalRow(
                    id: leftover.url.path, mark: !model.canUninstall || !model.canChoose(leftover) ? .unavailable : model.isChosen(leftover) ? .on : .off,
                    text: leftover.url.lastPathComponent, detail: leftover.url.deletingLastPathComponent().displayPath, trailing: leftover.measurement.allocated.formattedBytes,
                    url: leftover.url, space: { model.toggle([leftover.url]) }, enter: { model.toggle([leftover.url]) }
                ))
                let note = [leftover.needsAdministrator ? "Owned by the system: remove it in the app" : nil, model.note(for: leftover)].compactMap { $0 }.joined(separator: ". ")
                if !note.isEmpty { rows += TerminalRow.note(note, indent: 3, style: .caution, width: detail.width - 5) }
            }
            rows.append(.blank)
        }
        draw(rows, pane: "uninstall-detail", in: detail, ground: Orbit.card, on: &canvas)
    }

    // MARK: Debloat

    private func debloat(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let model = model.debloat
        if !model.hasLoadedApps { return message("Finding Apple's apps…", "", area, &canvas) }
        if let error = model.loadError { return message("Couldn't list your apps", error, area, &canvas) }
        if let card = sideCard(&area, &canvas) {
            let ticked = model.tickedRows, bytes = ticked.reduce(0) { $0 + model.selectedBytes($1) }, all = (model.apps + model.installers).reduce(0) { $0 + $1.total }
            summary(
                ticked.enumerated().map { ($1.app.name, model.selectedBytes($1), Orbit.branch($0)) }, rest: all - min(bytes, all), title: bytes.formattedBytes, note: ticked.count == 1 ? "1 app" : "\(ticked.count) apps",
                words: model.footerText, action: ("Remove…", !ticked.isEmpty, { model.beginRemove() }), in: card, &canvas
            )
        } else {
            foot(model.footerText, nil, &area, &canvas)
        }
        head("Debloat", ["Removes Apple's App Store apps and what they install. macOS's built-in apps are locked by macOS.", model.headline], &area, &canvas)
        var rows: [TerminalRow] = []
        for (title, apps) in [("Apple apps you can remove", model.apps), ("Installers", model.installers)] where !apps.isEmpty {
            rows.append(.header(title))
            for row in apps { rows += block(row, model, width: area.width - 5) }
            rows.append(.blank)
        }
        if !model.locked.isEmpty {
            rows.append(.header("Part of \(Here.system) (locked)", trailing: model.locked.reduce(0) { $0 + (model.lockedSizes[$1.url] ?? 0) }.formattedBytes))
            rows += model.locked.map { TerminalRow(id: $0.url.path, mark: .unavailable, text: $0.name, style: .dim, detail: "Locked by \(Here.system)", trailing: model.lockedSizes[$0.url]?.formattedBytes ?? "–", trailingStyle: .dim, url: $0.url) }
        }
        draw(rows, pane: SidebarItem.debloat.rawValue, in: area, on: &canvas)
    }

    private func block(_ row: DebloatApp, _ model: DebloatModel, width: Int) -> [TerminalRow] {
        let isTicked = model.isTicked(row), isOpen = model.expanded.contains(row.id)
        let size = row.plan == nil ? (row.failure == nil ? "Measuring…" : "–")
            : isTicked ? "\(model.selectedBytes(row).formattedBytes) selected of \(row.total.formattedBytes)" : "\(row.total.formattedBytes) on disk"
        var rows = [TerminalRow(
            id: row.id.path, mark: !model.canTick(row) ? .unavailable : isTicked ? .on : .off, text: "\(isOpen ? "▾" : "▸") \(row.app.name)", trailing: size, trailingStyle: isTicked ? .plain : .dim, url: row.app.url,
            space: { model.setTicked(!isTicked, row) }, enter: { if isOpen { model.expanded.remove(row.id) } else { model.expanded.insert(row.id) } }
        )]
        if let reason = row.failure ?? row.plan?.blocker { rows += TerminalRow.note(reason, indent: 5, width: width) }
        guard isOpen, let plan = row.plan else { return rows }
        for leftover in plan.leftovers {
            let isChosen = isTicked && model.isChosen(leftover, of: row)
            rows.append(TerminalRow(
                id: row.id.path + "\n" + leftover.url.path, mark: !isTicked || !model.canChoose(leftover) ? .unavailable : isChosen ? .on : .off,
                text: leftover.url.lastPathComponent, detail: leftover.url.deletingLastPathComponent().displayPath, trailing: leftover.measurement.allocated.formattedBytes, trailingStyle: isChosen ? .plain : .dim, indent: 5,
                url: leftover.url, space: { if isTicked { model.setChosen(!isChosen, leftover, of: row) } }
            ))
            let note = [leftover.needsAdministrator ? "Owned by the system: remove it in the app" : nil, model.note(for: leftover, of: row)].compactMap { $0 }.joined(separator: ". ")
            if !note.isEmpty { rows += TerminalRow.note(note, indent: 8, style: .caution, width: width) }
        }
        if !row.runtimes.isEmpty {
            let isChosen = isTicked && model.runtimesChosen(row)
            rows.append(TerminalRow(
                id: row.id.path + "\nruntimes", mark: !isTicked ? .unavailable : isChosen ? .on : .off, text: "Simulator runtimes (\(row.runtimes.map(\.name).joined(separator: ", ")))",
                trailing: row.runtimeBytes.formattedBytes, trailingStyle: isChosen ? .plain : .dim, indent: 5, space: { if isTicked { model.setRuntimesChosen(!isChosen, row) } }
            ))
            let note = ["Deleted by Xcode's tool, not moved to the Trash.", DebloatModel.runtimeNote, model.runtimeNote(row).map { $0 + "." }].compactMap { $0 }.joined(separator: " ")
            rows += TerminalRow.note(note, indent: 8, style: .caution, width: width)
        }
        for note in plan.notes { rows += TerminalRow.note(note, indent: 5, width: width) }
        return rows
    }

    // MARK: Questions

    private func dialog(for confirmation: UninstallConfirmation) -> TerminalDialog {
        let uninstall = model.uninstall
        let name = confirmation.plan.app.name, count = confirmation.leftovers.count
        let isOver = confirmation.report != nil || confirmation.errorMessage != nil
        return TerminalDialog(
            title: isOver ? (confirmation.errorMessage == nil ? "Done" : "\(name) was not uninstalled") : "Uninstall \(name)?",
            lines: [confirmation.errorMessage ?? (isOver ? "Empty the \(Here.trash) in \(Here.fileManager) to free the space."
                : (count == 0 ? "\(name) moves to the \(Here.trash)." : "\(name) and \(count == 1 ? "1 item" : "\(count) items") it left behind move to the \(Here.trash).")
                    + " Put them back from History until you empty the \(Here.trash), which is when the space is freed.")] + confirmation.notes,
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
            rows: Self.rows(confirmation.rows, report: confirmation.report, notMoved: confirmation.notMoved), confirm: isOver ? nil : "Move to \(Here.trash)", isWorking: confirmation.isWorking,
            onConfirm: { Task { await debloat.confirm() } }, onClose: { debloat.confirmation = nil }
        )
    }
}

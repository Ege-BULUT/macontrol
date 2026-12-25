import Cleaner
import Foundation
import MacontrolCore
import ScanEngine

/// Duplicates, Startup and Memory, in the words of the window's screens.
extension TerminalUI {
    // MARK: Duplicates

    func duplicates(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let model = model.duplicates
        guard !model.groups.isEmpty else {
            // A click on a button is its key, which would be typed.
            if isFiltering { return message(model.headline, folderLine.joined(separator: " "), buttons: [], area, &canvas) }
            if model.isScanning { return message(model.headline, model.subheadline, buttons: [("Stop", "x")], area, &canvas) }
            return message(model.headline, model.subheadline, buttons: [(model.hasScanned ? "Compare again" : "Compare files in Home", "r"), ("Another folder…", "f")], area, &canvas)
        }
        if let card = sideCard(&area, &canvas) {
            let chosen = model.estimate.bytes ?? model.chosen.reduce(0) { $0 + $1.allocated }
            summary(
                [("Selected", chosen, Orbit.accent)], rest: model.extraBytes - min(chosen, model.extraBytes), title: chosen.formattedBytes, note: model.chosen.count == 1 ? "1 copy" : "\(model.chosen.count) copies",
                words: model.footnote, action: ("Review and Remove…", !model.selection.isEmpty, { model.beginReview() }), in: card, &canvas
            )
        } else {
            foot(model.selectionSummary, model.footnote, &area, &canvas)
        }
        head(model.headline, [model.subheadline] + folderLine, &area, &canvas)
        if copyRows.groups != model.groups || copyRows.selection != model.selection { copyRows = (model.groups, model.selection, Self.rows(of: model)) }
        draw(copyRows.rows, pane: SidebarItem.duplicates.rawValue, in: area, on: &canvas)
    }

    private static func rows(of model: DuplicatesModel) -> [TerminalRow] {
        var rows: [TerminalRow] = []
        for group in model.groups {
            rows.append(.header(group.files[0].url.lastPathComponent, trailing: DuplicatesModel.title(group)))
            for file in group.files {
                let canCheck = model.canCheck(file, in: group), isChecked = model.isChecked(file)
                rows.append(TerminalRow(
                    id: file.url.path, mark: !canCheck ? .unavailable : isChecked ? .on : .off, text: file.url.displayPath, style: canCheck ? .plain : .dim,
                    trailing: !canCheck ? "Stays" : file == group.files[0] && !isChecked ? "Suggested to keep" : file.created?.formatted(date: .abbreviated, time: .omitted) ?? "",
                    trailingStyle: canCheck ? .dim : TerminalStyle(foreground: Orbit.safe), url: file.url, space: { model.toggle(file.url) }, enter: { model.toggle(file.url) }
                ))
            }
            rows.append(.blank)
        }
        return rows
    }

    func pressInDuplicates(_ key: TerminalKey) {
        let model = model.duplicates
        switch key {
        case .character("h"): if !model.isScanning { model.scan(.home) }
        // Also while it scans: the letters of the path would be keys otherwise, and "a", "m" and "y" move files.
        case .character("f"): (isFiltering, folder, isFolderMissing) = (true, "", false)
        case .character("x"): model.stop()
        case .character("a"): model.chooseAll(!model.hasAllChosen)
        case .character("m"): model.beginReview()
        default: break
        }
    }

    /// The folder being typed after `f`.
    private var folderLine: [String] { isFiltering ? ["Folder: \(folder)▏"] + (isFolderMissing ? ["There is no such folder."] : []) : [] }

    /// A folder dropped on a terminal arrives as a shell would want it: `/My\ Files `, or in quotes.
    static func unquoted(_ pasted: String) -> String {
        let path = pasted.trimmingCharacters(in: .whitespacesAndNewlines)
        if path.count > 1, let quote = path.first, quote == "'" || quote == "\"", path.last == quote { return String(path.dropFirst().dropLast()) }
        #if os(Windows)
        return path
        #else
        return path.replacing(/\\(.)/) { String($0.output.1) }
        #endif
    }

    func compareTypedFolder() {
        let url = Here.url(typed: folder)
        var isFolder: ObjCBool = false
        guard !folder.isEmpty, FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder), isFolder.boolValue else { return isFolderMissing = true }
        isFiltering = false
        model.duplicates.scan(.folder(url))
    }

    func dialog(for review: DuplicateReview) -> TerminalDialog {
        let model = model.duplicates, count = review.items.count
        return TerminalDialog(
            title: review.report?.summary(of: count) ?? (count == 1 ? "Move 1 copy to the \(Here.trash)?" : "Move \(count) copies to the \(Here.trash)?"),
            lines: review.report.map(Self.afterwards) ?? [model.estimate.question],
            warning: review.cloudCount == 0 || review.report != nil ? nil : "\(DiskMapText.itemCount(review.cloudCount)) in \(Here.cloudDrive): they go from every device.",
            rows: Self.rows(review.items.map { TrashSheetRow(url: $0.url, bytes: $0.allocated) }, report: review.report, notMoved: [:]),
            confirm: review.report == nil ? "Move to \(Here.trash)" : nil, canConfirm: review.canConfirm, isWorking: review.isWorking,
            option: review.cloudCount == 0 || review.report != nil ? nil : TerminalDialog.Option(
                key: "c", words: "\(review.cloudConfirmed ? "[x]" : "[ ]") Remove from \(Here.cloudDrive) on every device", press: { model.review?.cloudConfirmed.toggle() }
            ),
            onStop: model.stopReview,
            onConfirm: { Task { await model.confirmReview() } }, onClose: { model.review = nil }
        )
    }

    // MARK: Startup

    func startup(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let model = model.startup
        let note = TerminalCanvas.wrap(StartupModel.systemsOwn, to: area.width - 4)
        if area.height > 16 {
            let box = area.cutBottom(note.count + 1)
            for (index, line) in note.enumerated() { canvas.put(line, x: box.x + 2, y: box.y + 1 + index, style: .dim) }
        }
        head(model.headline, [model.subheadline], &area, &canvas)
        // Before a key moved it, the cursor is on the first one.
        let chosen = cursors[SidebarItem.startup.rawValue] ?? model.groups.first?.items.first?.id
        var rows: [TerminalRow] = []
        for group in model.groups {
            rows.append(.header(group.title))
            for item in group.items {
                func flip() { Task { await model.set(item, !item.isOn) } }
                let canSwitch = item.control == .user, isChosen = chosen == item.id
                rows.append(TerminalRow(
                    id: item.id, text: item.name, style: item.isOn ? .plain : .dim, detail: item.when, trailing: canSwitch ? "" : item.isOn ? "On" : "Off", trailingStyle: .dim,
                    button: canSwitch ? (words: model.switching.contains(item.id) ? "…" : item.isOn ? "On" : "Off", press: { flip() }) : nil,
                    url: item.file, space: canSwitch ? { flip() } : nil
                ))
                if isChosen { rows += TerminalRow.note(StartupModel.program(of: item), indent: 3, width: area.width - 5) }
                if let words = model.problems[item.id] ?? (item.isMissing ? StartupModel.missing : nil) { rows += TerminalRow.note(words, indent: 3, style: .caution, width: area.width - 5) }
            }
            rows.append(.blank)
        }
        draw(rows, pane: SidebarItem.startup.rawValue, in: area, on: &canvas)
    }

    // MARK: Memory

    func memory(_ given: Area, _ canvas: inout TerminalCanvas) {
        var area = given
        let model = model.memory, colors: [UInt32] = [Orbit.accent, Orbit.branch(1), 0x525863]
        if let reading = model.reading, let card = sideCard(&area, &canvas) {
            summary(
                model.parts.filter { $0.place < colors.count }.map { ($0.name, $0.bytes, colors[$0.place]) }, rest: reading.available, title: reading.available.formattedBytes, note: "available",
                words: MemoryModel.footnote, action: ("Quit…", !model.chosen.isEmpty, { model.beginReview() }), in: card, &canvas
            )
        } else {
            foot(model.selectionSummary, MemoryModel.footnote, &area, &canvas)
        }
        head(model.headline, [model.subheadline], &area, &canvas)
        let largest = model.rows.first?.program.bytes ?? 1
        var rows: [TerminalRow] = []
        for (title, isApps) in [("Apps you can quit", true), (MemoryModel.cannotQuit, false)] {
            let shown = model.rows.filter { $0.canQuit == isApps }
            guard !shown.isEmpty else { continue }
            rows.append(.header(title))
            if !isApps { rows += TerminalRow.note(MemoryModel.noQuit, indent: 0, width: area.width - 5) }
            for row in shown {
                func tick() { model.setChecked(!model.isChecked(row), row) }
                rows.append(TerminalRow(
                    id: row.id, mark: isApps ? (model.isChecked(row) ? .on : .off) : .none, text: row.program.name, style: isApps ? .plain : .dim,
                    detail: row.program.processes.count > 1 ? "\(row.program.processes.count) processes" : "", trailing: row.program.bytes.formattedBytes, trailingStyle: isApps ? .plain : .dim,
                    share: isApps ? Double(row.program.bytes) / Double(max(largest, 1)) : nil, space: isApps ? { tick() } : nil, enter: isApps ? { tick() } : nil
                ))
            }
            rows.append(.blank)
        }
        if !rows.isEmpty { rows += TerminalRow.note(MemoryModel.aboutTheList, indent: 0, width: area.width - 5) }
        // The list sorts itself again every few seconds: the cursor stays with its row, and with the place when the row is gone.
        let pane = SidebarItem.memory.rawValue, ids = rows.compactMap(\.id)
        if let place = ids.firstIndex(where: { $0 == cursors[pane] }) {
            memoryPlace = place
        } else if !ids.isEmpty {
            cursors[pane] = ids[min(memoryPlace, ids.count - 1)]
        }
        draw(rows, pane: pane, in: area, on: &canvas)
    }

    func dialog(for review: MemoryReview) -> TerminalDialog {
        let model = model.memory
        return TerminalDialog(
            title: review.title, lines: [review.message],
            rows: review.rows.map { row in
                let state = review.stillOpen.map { $0.contains(row.id) ? "Still open  " : "Quit  " } ?? ""
                return TerminalRow(text: row.program.name, trailing: state + row.program.bytes.formattedBytes)
            },
            confirm: review.stillOpen == nil ? "Quit" : nil, isWorking: review.isWorking,
            onConfirm: { Task { await model.confirmReview() } }, onClose: { model.review = nil }
        )
    }
}

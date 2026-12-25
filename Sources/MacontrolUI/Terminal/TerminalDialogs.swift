import AgentKit
import Foundation
import MacontrolCore
import Safety

/// The questions before anything moves, and what happened, in the words of the app's sheets.
extension TerminalUI {
    /// The question or result on top of the screen, whichever model has one open.
    var dialog: TerminalDialog? {
        if showsUpdates { return updatesDialog }
        if let approving { return dialog(for: approving) }
        if let review = model.clean.review { return dialog(for: review) }
        if let review = model.duplicates.review { return dialog(for: review) }
        if let review = model.memory.review { return dialog(for: review) }
        if let dialog = appDialog { return dialog }
        if let review = model.diskMap.review { return dialog(for: review) }
        return nil
    }

    /// Looking for a new version, installing it, and the switch for both.
    private var updatesDialog: TerminalDialog {
        let updates = model.updates, update = updates.available
        let state = update.map { "It is \(UInt64(max(0, $0.size)).formattedBytes) from GitHub. macontrol checks its signature, puts it in this one's place and keeps this one in the folder \"previous\" beside it. Then start mctl tui again." }
            ?? updates.checkedAt.map { "This is macontrol \(updates.current?.description ?? ""), the newest on \($0.formatted(date: .abbreviated, time: .shortened))." }
            ?? "This is macontrol \(updates.current?.description ?? "")."
        return TerminalDialog(
            title: update.map { "Update to macontrol \($0.version)?" } ?? "Updates",
            lines: [state, updates.isOn ? "When it starts, and once a day after that, macontrol reads the list of its releases on GitHub. Nothing about you or this \(Here.computer) is sent." : "macontrol does not look for new versions on its own."],
            warning: updates.problem, rows: [], confirm: update == nil ? "Look now" : "Update", isWorking: updates.isChecking || updates.isInstalling,
            option: .init(key: "s", words: updates.isOn ? "Stop looking at every start" : "Look at every start") { updates.isOn.toggle() },
            onConfirm: { Task { if update == nil { await updates.check() } else { await updates.install() } } },
            onClose: { [weak self] in self?.showsUpdates = false }
        )
    }

    static func title(_ count: Int) -> String { count == 1 ? "Move 1 item to the \(Here.trash)?" : "Move \(count) items to the \(Here.trash)?" }

    static func row(_ url: URL, _ bytes: UInt64) -> TerminalRow {
        TerminalRow(text: url.displayPath, trailing: bytes.formattedBytes)
    }

    static func rows(_ items: [TrashSheetRow], report: TrashReport?, notMoved: [URL: String]) -> [TerminalRow] {
        let outcomes = Dictionary((report?.outcomes ?? []).map { ($0.url.path, $0) }, uniquingKeysWith: { first, _ in first })
        return items.flatMap { item -> [TerminalRow] in
            var rows = [row(item.url, item.bytes)]
            if report != nil, let reason = notMoved[item.url] {
                rows += TerminalRow.note("Not moved: \(reason)", indent: 2, style: .caution, width: 72)
            } else if let outcome = outcomes[item.url.path] {
                rows += TerminalRow.note(outcome.words, indent: 2, style: outcome.isRemoved ? TerminalStyle(foreground: Orbit.safe) : .caution, width: 72)
            }
            return rows
        }
    }

    private func dialog(for session: AgentSession) -> TerminalDialog {
        let agent = model.agent
        return TerminalDialog(
            title: Self.title(session.chosen.count),
            lines: ["\(session.agent) prepared this. \(session.chosenBytes.formattedBytes) on disk. Put them back from History until you empty the \(Here.trash), which is when the space is freed."],
            rows: session.chosen.map { Self.row($0.url, $0.bytes) }, confirm: "Move to \(Here.trash)",
            onConfirm: { [weak self] in
                self?.approving = nil
                Task { await agent.approve(seen: session) }
            },
            onClose: { [weak self] in self?.approving = nil }
        )
    }

    /// What is left to do. Nothing, when nothing moved.
    static func afterwards(_ report: TrashReport) -> [String] {
        report.trashedURLs.isEmpty ? ["Nothing was moved to the \(Here.trash)."] : ["Empty the \(Here.trash) in \(Here.fileManager) to free the space."]
    }

    private func dialog(for review: CleanReview) -> TerminalDialog {
        let clean = model.clean
        let rows = review.items.map { TrashSheetRow(url: $0.url, bytes: $0.measurement.allocated) }
        return TerminalDialog(
            title: review.report == nil ? Self.title(review.items.count) : "Done", lines: review.report.map(Self.afterwards) ?? [clean.reviewMessage],
            warning: review.report == nil ? review.warning : nil, rows: Self.rows(rows, report: review.report, notMoved: review.notMoved),
            confirm: review.report == nil ? "Move to \(Here.trash)" : nil, isWorking: review.isWorking,
            onConfirm: { Task { await clean.confirmReview() } }, onClose: { clean.review = nil }
        )
    }

    private func dialog(for review: ReviewState) -> TerminalDialog {
        let map = model.diskMap
        if case .done(let outcomes) = review.phase {
            let moved = outcomes.count { $0.status == .inTrash }
            return TerminalDialog(
                title: moved == 0 ? "Nothing was moved" : "Moved \(DiskMapText.itemCount(moved)) to the \(Here.trash)", lines: ["Put them back from History until you empty the \(Here.trash)."],
                rows: outcomes.flatMap { outcome -> [TerminalRow] in
                    let row = TerminalRow(text: outcome.name, trailing: outcome.bytes.formattedBytes)
                    if case .notMoved(let words) = outcome.status { return [row] + TerminalRow.note(words, indent: 2, style: .caution, width: 72) }
                    return [row]
                }, onClose: { map.review = nil }
            )
        }
        let frees: String = switch review.estimate {
        case .measuring: "Measuring what this frees…"
        case .measured(let estimate): "Frees \(review.isIncomplete ? "at least" : "about") \(estimate.freesNow.formattedBytes) once you empty the \(Here.trash)."
        case .unavailable: "\(DiskMapText.size(review.totalBytes, isLowerBound: review.isIncomplete)) on disk; how much of it is shared could not be measured."
        }
        let cloud = review.cloudItemCount
        let option = TerminalDialog.Option(key: "c", words: "\(review.cloudConfirmed ? "[x]" : "[ ]") Remove from \(Here.cloudDrive) on every device") {
            map.review?.cloudConfirmed.toggle()
        }
        return TerminalDialog(
            title: Self.title(review.items.count), lines: ["Put them back from History until you empty the \(Here.trash).", frees],
            warning: cloud == 0 ? nil : "\(DiskMapText.itemCount(cloud)) in \(Here.cloudDrive): they go from every device.", rows: review.items.map { Self.row($0.url, $0.bytes) },
            confirm: "Move to \(Here.trash)", canConfirm: review.canConfirm, isWorking: review.phase == .moving,
            option: cloud == 0 ? nil : option,
            onConfirm: { Task { await map.confirmReview() } }, onClose: { map.review = nil }
        )
    }
}

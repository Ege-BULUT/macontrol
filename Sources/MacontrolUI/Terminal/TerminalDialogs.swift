import AgentKit
import Foundation
import MacontrolCore
import Safety
import Uninstaller

/// The questions before anything moves, and what happened, in the words of the app's sheets.
extension TerminalUI {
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
                rows += TerminalRow.note(outcome.words, indent: 2, style: outcome.isRemoved ? TerminalStyle(foreground: Orbit.safe) : .caution, width: 72)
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

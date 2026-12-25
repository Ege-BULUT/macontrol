import AppKit
import MacontrolCore
import Safety
import SwiftUI
import UniformTypeIdentifiers

/// Lists every item that will move to the Trash, or be deleted in hardcore mode, runs it, then shows each item's
/// outcome. Nothing is truncated or summarised away: the list is the batch (F-0050).
struct TrashSheet: View {
    let title: String
    /// What happens, in the sheet's mode: `PermanentText.message(freesUpTo:)` for a permanent sheet.
    let message: String
    var warning: String?
    /// Steps and facts besides the moves (a background item stopped, a receipt left in place), listed verbatim.
    var notes: [String] = []
    let rows: [TrashSheetRow]
    let confirmTitle: String
    let report: TrashReport?
    /// Rows held back when the move ran, with the reason; they were never sent to the Trash.
    var notMoved: [URL: String] = [:]
    let isWorking: Bool
    var errorMessage: String?
    /// The mode the confirmation opened with.
    var mode: DeletionMode = .trash
    /// The restore-point box of a permanent sheet; nil hides it.
    var restorePoint: Binding<Bool>? = nil
    /// The rest of the hardcore state: trash-only items, free space, the restore point's progress, the measured result.
    var run = RemovalRun()
    /// The sheet's "Frees up to X", which the measured result is compared with. Nil: the rows' sizes.
    var freesUpTo: UInt64?
    /// The box to tick when some items are in the cloud, and how many are.
    var cloud: (count: Int, isConfirmed: Binding<Bool>)?
    /// For work that can take long: a Stop button while it runs.
    var onStop: (() -> Void)?
    /// "Delete Permanently" after the restore point failed.
    var onGoOnWithoutRestorePoint: () -> Void = {}
    let onConfirm: () -> Void
    let onClose: () -> Void

    private var isPermanent: Bool { mode == .permanent }

    private var outcomes: [URL: TrashOutcome] {
        Dictionary((report?.outcomes ?? []).map { ($0.url, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var total: UInt64 { rows.reduce(0) { $0 + $1.bytes } }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(20)
            if showsStrip { PermanentStrip() }
            Divider()
            // Notes scroll with the items: in the fixed header, a long list of them squeezed the items to a sliver.
            // They come after the items, so what the sheet removes is on screen without scrolling.
            List {
                ForEach(sections, id: \.title) { section in
                    if let title = section.title {
                        Section(title) { rowViews(section.rows) }
                    } else {
                        rowViews(section.rows)
                    }
                }
                if report == nil && !notes.isEmpty {
                    Section("Also happens") {
                        ForEach(notes, id: \.self) { note in
                            Label(note, systemImage: "info.circle").foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .listStyle(.inset)
            if isPermanent, let restorePoint, report == nil {
                RestorePointBox(isOn: restorePoint, run: run, isWorking: isWorking)
            }
            if let cloud, cloud.count > 0, report == nil {
                Divider()
                Toggle("Remove \(DiskMapText.itemCount(cloud.count)) from \(Here.cloudDrive) on every device", isOn: cloud.isConfirmed)
                    .toggleStyle(.checkbox)
                    .disabled(isWorking)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
            }
            Divider()
            footer.padding(16)
        }
        .frame(width: 640, height: 540)
        // Esc closes a sheet even while Cancel is disabled; a confirm at work would then lose its result.
        .interactiveDismissDisabled(isWorking)
    }

    private func isTrashOnly(_ row: TrashSheetRow) -> Bool { isPermanent && run.trashOnly[row.url] != nil }

    /// The red strip: every permanent sheet until the result is in (DESIGN-debloat section 1.4, r2: ux 12).
    var showsStrip: Bool { isPermanent && report == nil }

    /// The item list's sections. A permanent sheet lists trash-only items (D4) apart, under "Moved to the Trash".
    var sections: [(title: String?, rows: [TrashSheetRow])] {
        guard report == nil, isPermanent || !notes.isEmpty else { return [(nil, rows)] }
        let deleted = rows.filter { !isTrashOnly($0) }
        let trashed = rows.filter(isTrashOnly)
        var sections: [(title: String?, rows: [TrashSheetRow])] = []
        if !deleted.isEmpty || trashed.isEmpty { sections.append((isPermanent ? PermanentText.listHeader : "Moves to the Trash", deleted)) }
        if !trashed.isEmpty { sections.append((PermanentText.trashOnlyHeader, trashed)) }
        return sections
    }

    private func rowViews(_ rows: [TrashSheetRow]) -> some View {
        let outcomes = outcomes
        return ForEach(rows) { row in
            TrashSheetRowView(
                row: row, outcome: outcomes[row.url], notMoved: notMoved[row.url], isDone: report != nil, mode: mode,
                trashOnly: run.trashOnly[row.url], note: report?.notes[row.url]
            )
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            headerIcon.font(.system(size: 36))
            VStack(alignment: .leading, spacing: 6) {
                Text(heading)
                    .font(.title3.weight(.semibold))
                Text(explanation)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let warning, report == nil {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Theme.cautionText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let errorMessage {
                    Label(errorMessage, systemImage: "xmark.octagon.fill")
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    var heading: String {
        guard let report else { return title }
        return isPermanent ? PermanentText.summary(deleted: report.deletedURLs.count, of: rows.count) : report.summary(of: rows.count)
    }

    var explanation: String {
        guard let report else {
            return run.promisesRestorePoint ? message + " " + PermanentText.restorePointSpace : message
        }
        guard isPermanent else {
            // Like `summary(of:)`: when nothing moved, nothing is in the Trash to put back.
            guard !report.trashedURLs.isEmpty else { return "Nothing was moved to the Trash." }
            return "Items stay in the Trash and still use their space. Put them back from History until you empty the Trash."
        }
        // Compared with what the deleted rows could free, not the whole sheet: refused items free nothing.
        let deleted = report.deletedURLs, deletedBytes = rows.filter { deleted.contains($0.url) }.reduce(0) { $0 + $1.bytes }
        return PermanentText.result(deletedAny: !deleted.isEmpty, freed: run.freed, estimate: min(freesUpTo ?? deletedBytes, deletedBytes))
    }

    @ViewBuilder
    private var headerIcon: some View {
        if let report {
            // Done means every row went where the sheet said: deleted, or to the Trash for trash-only rows.
            // Both sets are made from the whole report, so once and not for every row.
            let deleted = report.deletedURLs, removed = report.removedURLs
            let done = rows.allSatisfy { row in isPermanent && !isTrashOnly(row) ? deleted.contains(row.url) : removed.contains(row.url) }
            Image(systemName: done ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundStyle(done ? .green : .orange)
        } else if isPermanent {
            Image(systemName: "flame.circle.fill").foregroundStyle(Theme.danger)
        } else {
            Image(systemName: "trash.circle.fill").foregroundStyle(Color.accentColor)
        }
    }

    private var footer: some View {
        HStack {
            if let problem = run.restorePointProblem, report == nil {
                RestorePointProblem(problem: problem, onCancel: onClose, onDelete: onGoOnWithoutRestorePoint)
            } else {
                Text("\(rows.count == 1 ? "1 item" : "\(rows.count) items") · \(total.formattedBytes) on disk")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Spacer()
                if report == nil && errorMessage == nil {
                    if run.isCreatingRestorePoint {
                        Text(PermanentText.creatingRestorePoint).foregroundStyle(.secondary)
                    }
                    if isWorking { ProgressView().controlSize(.small) }
                    if isWorking, let onStop {
                        Button("Stop", action: onStop).keyboardShortcut(.cancelAction)
                    } else {
                        Button("Cancel", role: .cancel, action: onClose)
                            .keyboardShortcut(.cancelAction)
                            .disabled(isWorking)
                    }
                    AnswerButton(title: confirmTitle, role: .destructive, action: onConfirm)
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                        .disabled(isWorking || rows.isEmpty || cloud.map { $0.count > 0 && !$0.isConfirmed.wrappedValue } == true)
                } else {
                    AnswerButton(title: "Done", action: onClose).keyboardShortcut(.defaultAction)
                }
            }
        }
        .controlSize(.large)
    }
}

/// Answers a question, or closes a result. It can come up right where the last click was, so for a moment it does nothing:
/// the second half of a double click would answer what nobody has read.
struct AnswerButton: View {
    let title: String
    var role: ButtonRole?
    let action: () -> Void
    @State private var since = MapClock.now
    @Environment(\.answerWait) private var wait

    var body: some View {
        Button(title, role: role) { if MapClock.now - since > wait { action() } }
    }
}

extension EnvironmentValues {
    /// How long an answer waits, in seconds. Only tests change it.
    @Entry var answerWait = 0.4
}

/// The red strip inside every permanent sheet: the window's banner sits under the sheet (DESIGN-debloat section 1.4).
struct PermanentStrip: View {
    var body: some View {
        Label(PermanentText.strip, systemImage: "flame.fill")
            .font(.callout.weight(.semibold))
            .foregroundStyle(Theme.dangerText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 6)
            .background(Theme.dangerWash)
    }
}

/// The unchecked restore-point box of a permanent confirmation (DESIGN-debloat section 2.6).
struct RestorePointBox: View {
    @Binding var isOn: Bool
    let run: RemovalRun
    let isWorking: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(PermanentText.restorePointLabel, isOn: $isOn)
                .toggleStyle(.checkbox)
                .disabled(!run.canMakeRestorePoint || isWorking)
            Text(run.canMakeRestorePoint ? PermanentText.restorePointNote : run.restorePointUnavailable)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .overlay(alignment: .top) { Divider() }
    }
}

/// "Couldn't create a restore point: <reason>. Delete anyway?" with Cancel as the default (DESIGN-debloat section 2.6).
struct RestorePointProblem: View {
    let problem: String
    let onCancel: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Label(PermanentText.restorePointFailed(problem), systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(Theme.cautionText)
            .fixedSize(horizontal: false, vertical: true)
        Spacer()
        // Cancel is the default here: Return must never be the one that deletes (section 1.6).
        Button("Cancel", role: .cancel, action: onCancel)
            .keyboardShortcut(.defaultAction)
        AnswerButton(title: "Delete Permanently", role: .destructive, action: onDelete)
            .buttonStyle(.borderedProminent)
            .tint(.red)
    }
}

struct TrashSheetRowView: View {
    let row: TrashSheetRow
    let outcome: TrashOutcome?
    let notMoved: String?
    let isDone: Bool
    let mode: DeletionMode
    /// Why this row goes to the Trash even in hardcore mode (D4).
    let trashOnly: String?
    /// What Safety wants the user to know about an item that went, such as a LaunchDaemon still running until restart.
    let note: String?

    var body: some View {
        HStack(spacing: 10) {
            FileIcon(url: row.url, size: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.url.lastPathComponent).lineLimit(1)
                Text(row.url.displayPath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let notMoved {
                    Label("Not moved: \(notMoved)", systemImage: "pause.circle.fill")
                        .font(.caption)
                        .foregroundStyle(Theme.cautionText)
                } else if let outcome {
                    Label(outcome.words(in: mode), systemImage: outcome.isRemoved ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(outcome.isRemoved ? Theme.successText : Theme.cautionText)
                        .fixedSize(horizontal: false, vertical: true)
                    if let note {
                        Text(note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                } else if isDone {
                    Label("No result was reported for this item", systemImage: "questionmark.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if let trashOnly {
                    Label(trashOnly.prefix(1).uppercased() + trashOnly.dropFirst(), systemImage: "trash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 12)
            // What stayed behind is reachable from here even after its app or row is gone. An item stopped halfway
            // is in the Trash, not at its old path.
            if isDone && outcome?.leftItsPlace != true {
                Button("Reveal in Finder") { row.url.revealInFinder() }
                    .controlSize(.small)
            }
            Text(row.bytes.formattedBytes)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        .help(row.url.path)
    }
}

/// The item's Finder icon; a generic icon for its type when it is not on this Mac (demo data).
struct FileIcon: View {
    let url: URL
    let size: CGFloat

    /// Read once per path: `icon(forFile:)` touches the disk, and list rows redraw often.
    private static let cache = NSCache<NSString, NSImage>()

    var body: some View {
        Image(nsImage: Self.icon(for: url))
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
    }

    private static func icon(for url: URL) -> NSImage {
        if let cached = cache.object(forKey: url.path as NSString) { return cached }
        let icon = if FileManager.default.fileExists(atPath: url.path) {
            NSWorkspace.shared.icon(forFile: url.path)
        } else {
            NSWorkspace.shared.icon(for: placeholderType(of: url))
        }
        cache.setObject(icon, forKey: url.path as NSString)
        return icon
    }

    /// A declared extension (`.plist`) is a file; anything else (`com.example.Editor`) is taken as a folder.
    private static func placeholderType(of url: URL) -> UTType {
        if url.pathExtension == "app" { return .applicationBundle }
        guard let type = UTType(filenameExtension: url.pathExtension), !type.isDynamic else { return .folder }
        return type
    }
}

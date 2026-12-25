import AppKit
import MacontrolCore
import ScanEngine
import SwiftUI
import UniformTypeIdentifiers

/// Files that hold the same bytes, in groups. Nothing is ticked at first, and nothing moves without the review sheet.
struct DuplicatesScreen: View {
    @Bindable var model: DuplicatesModel
    @State private var highlighted: Set<URL> = []
    @State private var isChoosingFolder = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
        }
        .safeAreaInset(edge: .bottom) {
            if !model.groups.isEmpty { footer }
        }
        .navigationTitle("Duplicates")
        .task(id: model.estimateKey) { await model.refreshEstimate() }
        .fileImporter(isPresented: $isChoosingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { model.scan(.folder(url)) }
        }
        .sheet(item: $model.review) { DuplicatesReviewSheet(model: model, review: $0) }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            IconTile(systemImage: "doc.on.doc.fill", tint: .teal, size: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(model.headline).font(.title2.weight(.semibold)).monospacedDigit()
                Text(model.subheadline).foregroundStyle(.secondary).monospacedDigit().lineLimit(3)
            }
            Spacer(minLength: 16)
            if model.isScanning {
                Button("Stop") { model.stop() }
            } else if model.hasScanned {
                scanMenu("Scan Again")
            }
        }
        .controlSize(.large)
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
    }

    private func scanMenu(_ title: String) -> some View {
        Menu(title) {
            Button { model.scan(.home) } label: { Label(ScanScope.home.title, systemImage: ScanScope.home.systemImage) }
            Button("Choose Folder…") { isChoosingFolder = true }
        } primaryAction: {
            model.scan()
        }
        .fixedSize()
    }

    @ViewBuilder
    private var content: some View {
        if model.isScanning {
            Group {
                if case .comparing(let done, let total) = model.progress {
                    ProgressView(value: Double(done), total: Double(max(total, 1))).frame(maxWidth: 320)
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if model.groups.isEmpty {
            ContentUnavailableView {
                Label(!model.hasScanned ? "Nothing compared yet" : model.unreadNote == nil ? "Every file is one of a kind" : "No copies found", systemImage: model.hasScanned && model.unreadNote == nil ? "checkmark.seal" : "doc.on.doc")
            } description: {
                Text(model.hasScanned ? "Files smaller than \(ScanEngine.smallestDuplicate.formattedBytes) were left out." : "Pictures saved twice, downloads you already had, exports you moved and kept.")
            } actions: {
                if !model.hasScanned {
                    Button("Compare Files in Home") { model.scan(.home) }.buttonStyle(.borderedProminent)
                    Button("Choose Folder…") { isChoosingFolder = true }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            list
        }
    }

    private var list: some View {
        List(selection: $highlighted) {
            ForEach(model.groups) { group in
                Section {
                    ForEach(group.files) { file in DuplicateRow(model: model, group: group, file: file) }
                } header: {
                    HStack(spacing: 10) {
                        Image(nsImage: NSWorkspace.shared.icon(for: UTType(filenameExtension: group.files[0].url.pathExtension) ?? .data))
                            .resizable().frame(width: 22, height: 22).accessibilityHidden(true)
                        Text(group.files[0].url.lastPathComponent).font(.headline).foregroundStyle(.primary).lineLimit(1).truncationMode(.middle)
                        Text(DuplicatesModel.title(group)).foregroundStyle(.secondary).monospacedDigit().lineLimit(1).layoutPriority(1)
                        Spacer()
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .listStyle(.inset)
        .onKeyPress(.space) {
            model.toggle(highlighted)
            return .handled
        }
    }

    private var footer: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.selectionSummary).font(.headline).monospacedDigit()
                Text(model.footnote).font(.callout).foregroundStyle(.secondary).monospacedDigit()
            }
            Spacer()
            Button(model.hasAllChosen ? "Deselect All" : "Select All Copies") { model.chooseAll(!model.hasAllChosen) }
                .help("Ticks every file but one in each group: the one you left unticked, or else the one macontrol suggests")
            Button("Review and Remove…") { model.beginReview() }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(model.selection.isEmpty)
        }
        .controlSize(.large)
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

private struct DuplicateRow: View {
    let model: DuplicatesModel
    let group: DuplicateGroup
    let file: DuplicateFile

    var body: some View {
        let isChecked = model.isChecked(file), canCheck = model.canCheck(file, in: group)
        HStack(spacing: 12) {
            Toggle("Remove \(file.url.lastPathComponent)", isOn: Binding { isChecked } set: { model.setChecked($0, file, in: group) })
                .toggleStyle(.checkbox)
                .labelsHidden()
                .disabled(!canCheck)
                .help(canCheck ? "" : "One copy always stays.")
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 3) {
                Text(file.url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                Text(file.url.deletingLastPathComponent().displayPath).font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
            Spacer(minLength: 12)
            if !canCheck {
                Text("Stays").font(.caption.weight(.semibold)).foregroundStyle(Theme.successText)
            } else if file == group.files[0] && !isChecked {
                Text("Suggested to keep").font(.caption).foregroundStyle(.secondary)
            }
            Text(file.created?.formatted(date: .abbreviated, time: .omitted) ?? "")
                .font(.callout).monospacedDigit().foregroundStyle(.secondary).frame(width: 96, alignment: .trailing)
        }
        .padding(.vertical, 3)
        .contextMenu {
            Button("Reveal in Finder") { file.url.revealInFinder() }
            Button("Keep Only This One") { model.keepOnly(file, in: group) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isChecked ? "selected" : canCheck ? "not selected" : "stays")
    }
}

private struct DuplicatesReviewSheet: View {
    let model: DuplicatesModel
    let review: DuplicateReview

    var body: some View {
        let current = model.review ?? review, count = current.items.count, permanent = current.run.isPermanent
        let rows = current.items.map { TrashSheetRow(url: $0.url, bytes: $0.allocated) }
        TrashSheet(
            title: permanent ? PermanentText.title(count: count) : (count == 1 ? "Move 1 copy to the Trash?" : "Move \(count) copies to the Trash?"),
            message: permanent ? PermanentText.message(freesUpTo: model.estimate.bytes ?? current.run.bytes(of: rows)) : model.estimate.question,
            rows: rows, confirmTitle: permanent ? PermanentText.confirm : "Move to Trash", report: current.report, isWorking: current.isWorking, mode: current.run.mode,
            restorePoint: permanent ? Binding { model.review?.run.wantsRestorePoint ?? false } set: { model.review?.run.wantsRestorePoint = $0 } : nil,
            run: current.run, freesUpTo: model.estimate.bytes,
            cloud: (current.cloudCount, Binding { model.review?.cloudConfirmed ?? false } set: { model.review?.cloudConfirmed = $0 }), onStop: model.stopReview,
            onGoOnWithoutRestorePoint: { Task { await model.confirmWithoutRestorePoint() } },
            onConfirm: { Task { await model.confirmReview() } }, onClose: { model.review = nil }
        )
    }
}

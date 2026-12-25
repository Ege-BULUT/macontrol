import AppKit
import Cleaner
import MacontrolCore
import SwiftUI

/// What holds the memory, and a way to quit apps. No "free up" button: emptying caches makes a Mac slower, not faster.
struct MemoryScreen: View {
    @Bindable var model: MemoryModel
    @State private var highlighted: Set<String> = []

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center, spacing: 14) {
                    IconTile(systemImage: "memorychip.fill", tint: .indigo, size: 40)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(model.headline).font(.title2.weight(.semibold)).monospacedDigit()
                        Text(model.subheadline).foregroundStyle(.secondary).monospacedDigit().lineLimit(3)
                    }
                }
                MemoryBar(parts: model.parts)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
            Divider()
            list
        }
        .safeAreaInset(edge: .bottom) { footer }
        .navigationTitle("Memory")
        .task { await model.follow() }
        .sheet(item: $model.review) { MemorySheet(model: model, review: $0) }
    }

    private var list: some View {
        List(selection: $highlighted) {
            let apps = model.rows.filter(\.canQuit), others = model.rows.filter { !$0.canQuit }
            if !apps.isEmpty { Section("Apps you can quit") { ForEach(apps) { row($0) } } }
            if !others.isEmpty { Section(MemoryModel.cannotQuit) { ForEach(others) { row($0) } } }
            if !model.rows.isEmpty { Text(MemoryModel.aboutTheList).font(.callout).foregroundStyle(.secondary).padding(.vertical, 6).selectionDisabled() }
        }
        .listStyle(.inset)
        .onKeyPress(.space) {
            model.toggle(highlighted)
            return .handled
        }
    }

    private func row(_ row: MemoryRow) -> some View {
        HStack(spacing: 12) {
            if row.canQuit {
                Toggle("Select \(row.program.name)", isOn: Binding { model.isChecked(row) } set: { model.setChecked($0, row) })
                    .toggleStyle(.checkbox).labelsHidden().frame(width: 20)
            } else {
                Color.clear.frame(width: 20, height: 1)
            }
            Image(nsImage: NSWorkspace.shared.icon(forFile: row.id)).resizable().frame(width: 24, height: 24).accessibilityHidden(true)
            Text(row.program.name).lineLimit(1)
            if row.program.processes.count > 1 { Text("\(row.program.processes.count) processes").font(.caption).foregroundStyle(.secondary) }
            Spacer(minLength: 12)
            Text(row.program.bytes.formattedBytes).monospacedDigit().foregroundStyle(row.canQuit ? .primary : .secondary)
        }
        .padding(.vertical, 2)
        .help(row.canQuit ? "" : MemoryModel.noQuit)
        .accessibilityElement(children: .combine)
        .accessibilityValue(row.canQuit ? (model.isChecked(row) ? "selected" : "not selected") : "cannot be selected")
    }

    private var footer: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.selectionSummary).font(.headline).monospacedDigit()
                Text(MemoryModel.footnote).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Quit…") { model.beginReview() }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(model.chosen.isEmpty)
        }
        .controlSize(.large)
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

/// How the memory is shared out, with a legend that carries the numbers.
private struct MemoryBar: View {
    let parts: [(name: String, bytes: UInt64, place: Int)]
    private static let colors: [Color] = [.indigo, .teal, .gray, .primary.opacity(0.12)]

    var body: some View {
        let total = max(parts.reduce(0) { $0 + $1.bytes }, 1)
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { space in
                HStack(spacing: 2) {
                    ForEach(parts.indices, id: \.self) { index in
                        Rectangle().fill(Self.colors[parts[index].place])
                            .frame(width: max(0, space.size.width - 6) * Double(parts[index].bytes) / Double(total))
                    }
                }
            }
            .frame(height: 14)
            .clipShape(.rect(cornerRadius: 4))
            .accessibilityHidden(true)
            HStack(spacing: 20) {
                ForEach(parts.indices, id: \.self) { index in
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2).fill(Self.colors[parts[index].place]).frame(width: 10, height: 10).accessibilityHidden(true)
                        Text(parts[index].name)
                        Text(parts[index].bytes.formattedBytes).foregroundStyle(.secondary).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .font(.callout)
        }
    }
}

private struct MemorySheet: View {
    let model: MemoryModel
    let review: MemoryReview

    var body: some View {
        let current = model.review ?? review
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(current.title).font(.title3.weight(.semibold))
                Text(current.message).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            Divider()
            List(current.rows) { row in
                HStack(spacing: 12) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: row.id)).resizable().frame(width: 24, height: 24).accessibilityHidden(true)
                    Text(row.program.name).lineLimit(1)
                    Spacer()
                    if let stillOpen = current.stillOpen {
                        Text(stillOpen.contains(row.id) ? "Still open" : "Quit").foregroundStyle(stillOpen.contains(row.id) ? Theme.cautionText : Theme.successText)
                    }
                    Text(row.program.bytes.formattedBytes).monospacedDigit().foregroundStyle(.secondary)
                }
            }
            .listStyle(.inset)
            Divider()
            HStack {
                Spacer()
                if current.stillOpen == nil {
                    if current.isWorking { ProgressView().controlSize(.small) }
                    Button("Cancel", role: .cancel) { model.review = nil }.keyboardShortcut(.cancelAction).disabled(current.isWorking)
                    AnswerButton(title: "Quit") { Task { await model.confirmReview() } }.buttonStyle(.borderedProminent).disabled(current.isWorking)
                } else {
                    AnswerButton(title: "Done") { model.review = nil }.keyboardShortcut(.defaultAction)
                }
            }
            .controlSize(.large)
            .padding(16)
        }
        .frame(width: 460, height: 360)
        .interactiveDismissDisabled(current.isWorking)
    }
}

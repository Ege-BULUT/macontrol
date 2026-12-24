import AppKit
import MacontrolCore
import ServiceManagement
import SwiftUI

/// What starts on its own, each with a switch.
struct StartupScreen: View {
    let model: StartupModel
    @State private var highlighted: Set<StartupItem.ID> = []

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                IconTile(systemImage: "power", tint: .orange, size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text(model.headline).font(.title2.weight(.semibold)).monospacedDigit()
                    Text(model.subheadline).foregroundStyle(.secondary).lineLimit(3)
                }
                Spacer(minLength: 16)
                Button { Task { await model.reload() } } label: { Label("Look Again", systemImage: "arrow.clockwise") }
                    .disabled(model.isLoading)
            }
            .controlSize(.large)
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
            Divider()
            List(selection: $highlighted) {
                ForEach(model.groups, id: \.control) { group in
                    Section(group.title) { ForEach(group.items) { StartupRow(model: model, item: $0) } }
                }
            }
            .listStyle(.inset)
            .onKeyPress(.space) {
                Task { await model.toggle(highlighted) }
                return .handled
            }
        }
        .safeAreaInset(edge: .bottom) { footer }
        .navigationTitle("Startup")
        .task { await model.reload() }
        // Back from System Settings, where the other switches are.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in Task { await model.reload() } }
    }

    private var footer: some View {
        HStack(spacing: 16) {
            Text(StartupModel.systemsOwn).font(.callout).foregroundStyle(.secondary).lineLimit(3)
            Spacer()
            Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }.controlSize(.large)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

private struct StartupRow: View {
    let model: StartupModel
    let item: StartupItem

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: icon).resizable().frame(width: 28, height: 28).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name).lineLimit(1)
                Text(StartupModel.program(of: item))
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                if let problem = model.problems[item.id] {
                    Label(problem, systemImage: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(Theme.cautionText)
                } else if item.isMissing {
                    Label(StartupModel.missing, systemImage: "questionmark.folder").font(.caption).foregroundStyle(Theme.cautionText)
                }
            }
            Spacer(minLength: 12)
            Text(item.when).font(.callout).foregroundStyle(.secondary)
            if item.control == .user {
                Toggle("Start \(item.name) on its own", isOn: Binding { item.isOn } set: { isOn in Task { await model.set(item, isOn) } })
                    .toggleStyle(.switch).controlSize(.small).labelsHidden().disabled(model.switching.contains(item.id))
            } else {
                Text(item.isOn ? "On" : "Off").foregroundStyle(.secondary).frame(width: 38, alignment: .trailing)
            }
        }
        .padding(.vertical, 4)
        .contextMenu { if let file = item.file { Button("Reveal in Finder") { file.revealInFinder() } } }
        .accessibilityElement(children: .contain)
    }

    /// The app's own, so the row is recognised before it is read.
    private var icon: NSImage {
        let app = item.program.flatMap { path in path.range(of: ".app/").map { String(path[..<$0.lowerBound]) + ".app" } }
        return app.map { NSWorkspace.shared.icon(forFile: $0) } ?? NSWorkspace.shared.icon(for: .unixExecutable)
    }
}

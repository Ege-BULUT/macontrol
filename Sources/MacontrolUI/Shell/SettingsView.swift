import AgentKit
import AppKit
import SwiftUI

/// The Settings window: the permission state, the rules agents follow, and updates.
public struct SettingsView: View {
    let access: AccessModel
    let agent: AgentModel
    let updates: UpdateModel

    public init(access: AccessModel, agent: AgentModel, updates: UpdateModel) {
        self.access = access
        self.agent = agent
        self.updates = updates
    }

    public var body: some View {
        Form {
            Section("Permissions") {
                LabeledContent("Full Disk Access") {
                    HStack {
                        Text(access.isLimited ? "Off" : "On")
                            .foregroundStyle(access.isLimited ? Theme.cautionText : .secondary)
                        Button("Open System Settings") { access.openSettings() }
                    }
                }
                if access.isLimited {
                    Text("Not scanned without it: \(access.skippedFolders).")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            if let url = agent.rulesURL { AgentRulesSection(url: url, problems: agent.rules?.problems ?? []) }
            UpdateSection(updates: updates)
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            access.appDidBecomeActive()
        }
    }
}

/// The rules file is plain text the user edits in their own editor; the app only makes the first one.
private struct AgentRulesSection: View {
    let url: URL
    let problems: [String]
    @State private var failure: String?

    var body: some View {
        Section("Agents") {
            LabeledContent("Rules file") { Button("Edit Rules") { edit() } }
            Text("Without rules, agents may move Safe items to the Trash by themselves and ask you about everything else.")
                .font(.callout)
                .foregroundStyle(.secondary)
            ForEach(problems + [failure].compactMap { $0 }, id: \.self) { problem in
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(Theme.cautionText)
            }
        }
    }

    private func edit() {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            // Never over an existing file.
            if !FileManager.default.fileExists(atPath: url.path) { try Data(AgentRules.template.utf8).write(to: url, options: .withoutOverwriting) }
            failure = NSWorkspace.shared.open(url) ? nil : "No app opens text files. The rules are at \(url.path)."
        } catch {
            failure = "The rules file could not be made: \(error.localizedDescription)"
        }
    }
}

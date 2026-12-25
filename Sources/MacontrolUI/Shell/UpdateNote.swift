import MacontrolCore
import SwiftUI

/// At the foot of the sidebar, only when there is a newer macontrol.
struct UpdateNote: View {
    let updates: UpdateModel
    let update: AvailableUpdate
    /// Files are on the move, so this is no moment to restart.
    let isBusy: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("macontrol \(update.version.description) is out").fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.8)
                Link("What's New", destination: update.page).font(.callout)
            }
            if let problem = updates.problem {
                Text(problem).font(.callout).foregroundStyle(Theme.cautionText).fixedSize(horizontal: false, vertical: true)
            }
            if updates.isInstalled {
                Text("It is installed. Quit macontrol and open it again.").font(.callout).fixedSize(horizontal: false, vertical: true)
            } else if updates.isInstalling {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Updating…").foregroundStyle(.secondary)
                }
            } else {
                Button("Update and Reopen") { Task { await updates.install() } }
                    .disabled(isBusy)
                    .help(isBusy ? "Waits until macontrol is done with your files" : "Downloads \(UInt64(max(0, update.size)).formattedBytes) and opens the new version")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }
}

/// In Settings: the one thing macontrol asks the internet, and its switch.
struct UpdateSection: View {
    @Bindable var updates: UpdateModel

    var body: some View {
        Section("Updates") {
            Toggle("Look for a new version when macontrol opens", isOn: $updates.isOn).disabled(!updates.canCheck)
            LabeledContent(state) {
                Button("Look Now") { Task { await updates.check() } }.disabled(!updates.canCheck || updates.isChecking || updates.isInstalling)
            }
            Text("Reads the list of releases on GitHub. Nothing about you or this Mac is sent, and nothing is installed until you press the button.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var state: String {
        guard let current = updates.current else { return "This build is no release" }
        if updates.isChecking { return "Looking…" }
        if let update = updates.available { return "macontrol \(update.version) is out, this is \(current)" }
        if let problem = updates.problem { return problem }
        guard let checkedAt = updates.checkedAt else { return "This is macontrol \(current)" }
        return "macontrol \(current) was the newest on \(checkedAt.formatted(date: .abbreviated, time: .shortened))"
    }
}

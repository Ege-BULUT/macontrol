import AgentKit
import Cleaner
import MacontrolCore
import SwiftUI

/// A plan an agent prepared: every item with its reason, the disk before and after, and the user's decision.
struct AgentScreen: View {
    let model: AgentModel
    /// Shows a path on the Disk Map with the agent's words.
    let locate: (URL, String) -> Void

    var body: some View {
        Group {
            if let session = model.current {
                PlanView(model: model, session: session, locate: locate)
            } else if model.sessions.isEmpty {
                ContentUnavailableView(
                    "No plans yet",
                    systemImage: "list.bullet.clipboard",
                    description: Text("When an agent such as Claude Code or Codex prepares a cleanup with mctl, it shows up here. Nothing it can't rebuild moves until you approve it.")
                )
            } else {
                PlanList(model: model)
            }
        }
        .navigationTitle("Agent")
    }
}

private struct PlanList: View {
    let model: AgentModel

    var body: some View {
        List(model.sessions) { session in
            Button { model.open(session.id) } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(session.title).font(.headline).lineLimit(1)
                        Text("\(session.agent), \(session.updated.formatted(date: .abbreviated, time: .shortened))").foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(AgentText.state(session)).foregroundStyle(session.state == .waiting ? Theme.cautionText : .secondary)
                }
                .padding(.vertical, 6)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .listStyle(.inset)
    }
}

private struct PlanView: View {
    let model: AgentModel
    let session: AgentSession
    let locate: (URL, String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let forecast = SpaceForecast(session) { ForecastCard(forecast: forecast) }
                    ForEach(session.items) { item in
                        ReasonCardView(item: item, isTickable: model.canTick(item), isOpen: session.state == .waiting || session.state == .draft, setChecked: { model.setChecked($0, item) }) {
                            locate(item.url, item.card.why ?? item.card.effect)
                        }
                    }
                }
                .padding(Theme.pagePadding)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { footer }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(session.title).font(.title2.weight(.semibold)).lineLimit(2)
                Text("Prepared by \(session.agent). \(AgentText.state(session))").foregroundStyle(.secondary)
            }
            Spacer(minLength: 16)
            Button("All Plans") { model.close() }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
    }

    private var footer: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(AgentText.summary(session)).font(.headline).monospacedDigit()
                if let problem = model.problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(Theme.cautionText)
                } else {
                    Text(AgentText.footnote(session)).font(.callout).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if model.isWorking { ProgressView().controlSize(.small) }
            if !session.isDecided, !session.items.isEmpty {
                Button("Decline") { model.decline() }.disabled(!model.canDecide)
                // No Return shortcut: the plan opened by itself, and a stray key must not approve it.
                Button("Move to Trash") { Task { await model.approve() } }
                    .buttonStyle(.borderedProminent)
                    .disabled(!model.canDecide || session.chosen.isEmpty)
            }
        }
        .controlSize(.large)
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

/// One item: tick, name and size, then why the agent chose it, what changes without it and how it comes back.
private struct ReasonCardView: View {
    let item: AgentSession.Item
    let isTickable: Bool
    let isOpen: Bool
    let setChecked: (Bool) -> Void
    let locate: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            leading.frame(width: 20)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(item.name).font(.headline).lineLimit(1).truncationMode(.middle)
                    if let title = item.ruleTitle { Text(title).foregroundStyle(.secondary).lineLimit(1) }
                    Spacer(minLength: 12)
                    Text(item.safety.title).font(.callout.weight(.medium)).foregroundStyle(item.safety.textTint)
                    Text(item.bytes.formattedBytes).font(.headline).monospacedDigit().frame(minWidth: 84, alignment: .trailing)
                }
                Text(item.url.displayPath).font(.callout).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                if let note = item.message ?? (isOpen ? item.hold : nil) {
                    Label(note, systemImage: item.isBlocked || item.status == .notMoved ? "pause.circle.fill" : "hand.raised.fill")
                        .font(.callout)
                        .foregroundStyle(Theme.cautionText)
                }
                VStack(alignment: .leading, spacing: 4) {
                    if let why = item.card.why { row("Why", why) }
                    row("Without it", item.card.effect)
                    row("To undo", item.card.recovery)
                }
                .font(.callout)
                HStack(spacing: 14) {
                    if item.status != .inTrash {
                        Button("Show on Disk Map", action: locate)
                        Button("Reveal in Finder") { item.url.revealInFinder() }
                    }
                }
                .buttonStyle(.link)
                .font(.callout)
            }
        }
        .card()
        .opacity(item.isBlocked && isOpen ? 0.75 : 1)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(item.name), \(item.bytes.formattedBytes)")
    }

    @ViewBuilder
    private var leading: some View {
        switch item.status {
        case .inTrash: Image(systemName: "trash.fill").foregroundStyle(.secondary).accessibilityLabel("In Trash")
        case .notMoved: Image(systemName: "xmark.circle").foregroundStyle(Theme.cautionText).accessibilityLabel("Not moved")
        case .pending:
            Toggle("Move \(item.name) to the Trash", isOn: Binding(get: { item.checked }, set: { setChecked($0) }))
                .toggleStyle(.checkbox)
                .labelsHidden()
                .disabled(!isTickable)
        }
    }

    private func row(_ title: String, _ text: String) -> some View {
        // Not a Grid: it measures wrapping text at another width than it draws it, which cut the last line.
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            ZStack(alignment: .trailing) {
                Text("Without it").hidden().accessibilityHidden(true)
                Text(title).foregroundStyle(.secondary)
            }
            .fixedSize()
            Text(text).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
        }
    }
}

/// The disk now and after, one bar under the other on the same scale.
private struct ForecastCard: View {
    let forecast: SpaceForecast

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 10) {
            row("Now", planned: forecast.planned, free: forecast.freeBefore)
            row("After", planned: 0, free: forecast.freeAfter)
        }
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(forecast.freeBefore.formattedBytes) free now, up to \(forecast.freeAfter.formattedBytes) free once the Trash is emptied")
    }

    private func row(_ title: String, planned: UInt64, free: UInt64) -> some View {
        GridRow {
            Text(title).font(.headline)
            GeometryReader { proxy in
                let width = proxy.size.width, capacity = Double(forecast.capacity)
                HStack(spacing: 0) {
                    Rectangle().fill(.secondary.opacity(0.55)).frame(width: width * Double(forecast.capacity - free - planned) / capacity)
                    // At least a sliver, so a small plan on a big disk can be seen.
                    if planned > 0 { Rectangle().fill(Color.accentColor).frame(width: max(3, width * Double(planned) / capacity)) }
                    Spacer(minLength: 0)
                }
                .background(.quaternary)
                .clipShape(.rect(cornerRadius: 4))
            }
            .frame(height: 16)
            VStack(alignment: .trailing, spacing: 1) {
                Text("\(free.formattedBytes) free").monospacedDigit()
                Text(planned > 0 ? "\(planned.formattedBytes) \(forecast.isDone ? "in the Trash" : "in this plan")" : "at most, with the Trash emptied")
                    .font(.callout).foregroundStyle(.secondary).monospacedDigit()
            }
            .frame(minWidth: 190, alignment: .trailing)
        }
    }
}

/// Wording shared by the app and the terminal UI.
enum AgentText {
    static func state(_ session: AgentSession) -> String {
        switch session.state {
        case .draft: session.items.isEmpty ? "Points at one place" : "Still being prepared"
        case .waiting: "Waiting for you"
        case .applying: "Moving to the Trash"
        case .done: "Done"
        case .declined: "Declined, nothing moved"
        }
    }

    static func summary(_ session: AgentSession) -> String {
        if session.isDecided {
            let moved = session.items.count { $0.status == .inTrash }
            return moved == 0 ? "Nothing was moved" : "\(moved == 1 ? "1 item" : "\(moved) items") in the Trash, \(session.inTrashBytes.formattedBytes)"
        }
        let count = session.chosen.count
        return count == 0 ? "Nothing ticked" : "\(count == 1 ? "1 item" : "\(count) items") ticked, \(session.chosenBytes.formattedBytes)"
    }

    static func footnote(_ session: AgentSession) -> String {
        session.isDecided
            ? (session.inTrashBytes > 0 ? "Empty the Trash to free the space, or put items back from History." : "\(session.agent) knows your answer.")
            : "\(session.agent) sees your ticks and your answer."
    }
}

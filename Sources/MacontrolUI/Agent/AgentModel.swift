import AgentKit
import Cleaner
import Foundation
import MacontrolCore
import Observation

/// Plans agents prepared, and the one on screen. The app and the terminal UI share it; the file on disk is the truth,
/// so a tick here reaches the agent and an item the agent adds shows up here, within a second.
@Observable
public final class AgentModel {
    /// Newest first.
    public private(set) var sessions: [AgentSession]
    public private(set) var current: AgentSession?
    private(set) var isWorking = false
    /// Why the last tick or decision did not go through.
    private(set) var problem: String?
    /// Paths an approval on this screen moved, for the Disk Map to take off its map.
    var onMoved: ([URL]) -> Void = { _ in }
    /// Nil: demo data, nothing is read or moved.
    private let service: AgentService?

    public init(service: AgentService?, sessions: [AgentSession] = []) {
        self.service = service
        self.sessions = sessions
        self.current = sessions.first
    }

    /// Plans that wait for the user, for the sidebar's count.
    var waitingCount: Int { sessions.count { $0.state == .waiting } }
    var rulesURL: URL? { service?.rulesURL }
    var rules: AgentRules? { service?.rules }

    // MARK: Following the files

    public func reload() {
        guard let service, !isWorking else { return }
        let fresh = service.store.all()
        if fresh != sessions { sessions = fresh }
        let shown = current.flatMap { shown in fresh.first { $0.id == shown.id } }
        if shown != current { current = shown }
    }

    /// Until the caller is cancelled.
    func follow() async {
        while !Task.isCancelled {
            reload()
            try? await Task.sleep(for: .seconds(1))
        }
    }

    /// False when there is no such plan.
    @discardableResult
    public func open(_ id: String) -> Bool {
        reload()
        guard let session = sessions.first(where: { $0.id == id }) else { return false }
        current = session
        problem = nil
        return true
    }

    func close() {
        current = nil
        problem = nil
    }

    // MARK: Deciding

    var canDecide: Bool {
        guard let current, !isWorking else { return false }
        return current.isOpen && !current.items.isEmpty
    }

    func canTick(_ item: AgentSession.Item) -> Bool { canDecide && item.status == .pending && !item.isBlocked }

    func setChecked(_ checked: Bool, _ item: AgentSession.Item) {
        guard canTick(item) else { return }
        change { session in
            guard let index = session.items.firstIndex(where: { $0.path == item.path }) else { return }
            session.items[index].checked = checked
        }
    }

    private func change(_ change: (inout AgentSession) -> Void) {
        guard var session = current else { return }
        do {
            if let service {
                session = try service.store.update(session.id, change)
            } else {
                change(&session)
            }
            show(session)
            problem = nil
        } catch {
            problem = error.localizedDescription
        }
    }

    /// Moves the ticked items to the Trash, if the plan is still the one on screen (`seen`, for a confirmation that
    /// opened earlier).
    func approve(seen: Int? = nil) async {
        guard canDecide, let session = current, !session.chosen.isEmpty, let service else { return }
        isWorking = true
        problem = nil
        do {
            let done = try await service.apply(session.id, by: .person(revision: seen ?? session.revision))
            show(done)
            onMoved(done.items.filter { $0.status == .inTrash }.map(\.url))
        } catch {
            problem = error.localizedDescription
        }
        isWorking = false
        reload()
    }

    func decline() {
        guard canDecide, let session = current, let service else { return }
        do {
            show(try service.decline(session.id, revision: session.revision))
            problem = nil
        } catch {
            problem = error.localizedDescription
            reload()
        }
    }

    private func show(_ session: AgentSession) {
        current = session
        if let index = sessions.firstIndex(where: { $0.id == session.id }) { sessions[index] = session }
    }
}

/// The disk now, and once the plan is done and the Trash is empty.
struct SpaceForecast: Equatable {
    var capacity: UInt64
    var freeBefore: UInt64
    /// Ticked and not moved yet, or already in the Trash. Taking either away frees at most this much: clones share.
    var planned: UInt64
    var isDone: Bool

    init?(_ session: AgentSession) {
        guard let capacity = session.capacity, capacity > 0, let free = session.availableBefore else { return nil }
        self.capacity = capacity
        // Moving to the Trash frees nothing, so the reading after it is the better "before" once there is one.
        freeBefore = min(session.availableAfter ?? free, capacity)
        isDone = session.state == .done
        planned = min(isDone ? session.inTrashBytes : session.chosenBytes + session.inTrashBytes, capacity - freeBefore)
    }

    var freeAfter: UInt64 { freeBefore + planned }
}

extension AgentModel {
    public static func demo() -> AgentModel {
        func item(
            _ path: String, _ gigabytes: Double, rule: (id: String, title: String)?, safety: SafetyLevel, checked: Bool, why: String?,
            effect: String, hold: String? = nil, isBlocked: Bool = false
        ) -> AgentSession.Item {
            AgentSession.Item(
                path: "/Users/demo/" + path, identity: nil, bytes: UInt64(gigabytes * 1_000_000_000), rule: rule?.id, ruleTitle: rule?.title,
                safety: safety, checked: checked,
                card: AgentSession.ReasonCard(why: why, effect: effect, recovery: "Put it back from History until the \(Here.trash) is emptied."),
                hold: hold, isBlocked: isBlocked
            )
        }
        let plan = AgentSession(
            id: "3f9a1c07", title: "Make room for the Xcode update", agent: "Claude Code",
            items: [
                item("Library/Developer/Xcode/DerivedData/Sketchbook-fgh", 21.4, rule: ("xcode-derived-data", "Xcode build data"), safety: .safe, checked: true,
                     why: "You last opened Sketchbook in June.", effect: "Build products and indexes. Xcode rebuilds them on the next build, which takes longer once."),
                item("projects/shop/node_modules", 6.2, rule: nil, safety: .review, checked: false,
                     why: "No commit in this project for five months.",
                     effect: "The project stops running until you install its packages again.", hold: "Not in macontrol's catalog"),
                item(".local/share/claude/versions/2.1.346", 0.23, rule: ("claude-old-versions", "Old Claude Code versions"), safety: .review, checked: true,
                     why: "Twelve versions are installed and only the newest runs.",
                     effect: "Earlier versions Claude Code keeps after an update. The two newest stay.", hold: "Review: look before it goes"),
                item("Library/Caches/Google/Chrome", 0.92, rule: ("chrome-cache", "Chrome cache"), safety: .safe, checked: false, why: nil,
                     effect: "Chrome's disk cache only, never the profile.", hold: "Google Chrome is running", isBlocked: true),
            ],
            state: .waiting, available: 31_207_000_000, capacity: 494_384_795_648, now: Date(timeIntervalSince1970: 1_790_000_000)
        )
        return AgentModel(service: nil, sessions: [plan])
    }
}

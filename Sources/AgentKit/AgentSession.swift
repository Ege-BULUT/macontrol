import Cleaner
import Foundation
import MacontrolCore

/// What an agent prepared and a person decides about: one plan, shared by `mctl`, the terminal UI and the app.
///
/// It is a JSON file any program running as the user can write, so nothing here is trusted when items move:
/// `AgentService.apply` looks up each item's rule and safety level again and checks its identity.
public struct AgentSession: Codable, Sendable, Identifiable, Hashable {
    public enum State: String, Codable, Sendable {
        /// Being prepared, or nothing asked yet.
        case draft
        /// On screen, or sent to the phone: a person decides.
        case waiting
        case applying
        case done
        case declined
    }

    public var id: String
    /// Goes up with every change. A decision names the revision it was made on.
    public var revision: Int
    public var title: String
    /// Who prepared it, as it calls itself: "Claude Code".
    public var agent: String
    public var created: Date
    public var updated: Date
    public var state: State
    public var items: [Item]
    public var spotlight: Spotlight?
    /// Undo handles, one per apply.
    public var batches: [UUID]
    /// Free space when the plan was made and after the last apply.
    public var availableBefore: UInt64?
    public var availableAfter: UInt64?
    public var capacity: UInt64?

    public struct Item: Codable, Sendable, Identifiable, Hashable {
        public enum Status: String, Codable, Sendable {
            case pending, inTrash, notMoved
        }

        public var id: String { path }
        public var path: String
        public var identity: FileIdentity?
        public var bytes: UInt64
        /// The catalog rule that matched; nil for a path the agent named itself.
        public var rule: String?
        public var ruleTitle: String?
        public var safety: SafetyLevel
        public var checked: Bool
        public var card: ReasonCard
        /// Why the agent may not move it alone, or why it can't be moved now.
        public var hold: String?
        /// `hold` stands for people too: a "never" rule, a running app, a protected place. Shown, not tickable.
        public var isBlocked: Bool
        public var status: Status
        /// Why it was not moved.
        public var message: String?
        /// The file with the same bytes that stays. Both are compared again right before this one moves.
        public var copyOf: String?

        public var url: URL { URL(fileURLWithPath: path) }
        public var name: String { url.lastPathComponent }

        public init(
            path: String, identity: FileIdentity?, bytes: UInt64, rule: String?, ruleTitle: String?, safety: SafetyLevel,
            checked: Bool, card: ReasonCard, hold: String? = nil, isBlocked: Bool = false, status: Status = .pending, message: String? = nil,
            copyOf: String? = nil
        ) {
            self.path = path
            self.identity = identity
            self.bytes = bytes
            self.rule = rule
            self.ruleTitle = ruleTitle
            self.safety = safety
            self.checked = checked
            self.card = card
            self.hold = hold
            self.isBlocked = isBlocked
            self.status = status
            self.message = message
            self.copyOf = copyOf
        }
    }

    /// The three things a person wants to know before letting something go.
    public struct ReasonCard: Codable, Sendable, Hashable {
        /// The agent's reason, in its own words. Nil: only the catalog speaks.
        public var why: String?
        public var effect: String
        public var recovery: String

        public init(why: String?, effect: String, recovery: String) {
            self.why = why
            self.effect = effect
            self.recovery = recovery
        }
    }

    /// "Look at this": a place on the Disk Map, or an app in Uninstall, with the agent's note.
    public struct Spotlight: Codable, Sendable, Hashable {
        public var path: String
        public var note: String

        public init(path: String, note: String) {
            self.path = path
            self.note = note
        }
    }

    public init(
        id: String = AgentSession.newID(), title: String, agent: String, items: [Item] = [], spotlight: Spotlight? = nil,
        state: State = .draft, available: UInt64? = nil, capacity: UInt64? = nil, now: Date = Date()
    ) {
        self.id = id
        self.revision = 1
        self.title = title
        self.agent = agent
        self.created = now
        self.updated = now
        self.state = state
        self.items = items
        self.spotlight = spotlight
        self.batches = []
        self.availableBefore = available
        self.capacity = capacity
    }

    public static func newID() -> String { String(UUID().uuidString.lowercased().prefix(8)) }

    /// Ids become file names and arrive in `macontrol://` links, so nothing else is accepted.
    public static func isValid(id: String) -> Bool {
        id.utf8.count == 8 && id.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }

    public var pending: [Item] { items.filter { $0.status == .pending } }
    public var chosen: [Item] { pending.filter(\.checked) }
    public var chosenBytes: UInt64 { chosen.reduce(0) { $0 + $1.bytes } }
    public var inTrashBytes: UInt64 { items.filter { $0.status == .inTrash }.reduce(0) { $0 + $1.bytes } }
    public var isDecided: Bool { state == .done || state == .declined }
    /// Can still change and be decided. An apply that died halfway opens again after ten minutes; what it had moved is
    /// then missing at its path, and the rest can go.
    public var isOpen: Bool { !isDecided && (state != .applying || updated < Date().addingTimeInterval(-600)) }

    /// The link that opens it in the app.
    public var link: URL { URL(string: "macontrol://session/\(id)")! }

    public static func id(fromLink url: URL) -> String? {
        guard url.scheme == "macontrol", url.host() == "session" else { return nil }
        let id = url.lastPathComponent
        return isValid(id: id) ? id : nil
    }
}

public enum AgentError: Error, Hashable, LocalizedError {
    case noSuchSession(String)
    case changed
    case notOpen(AgentSession.State)
    case rules([String])
    case usage(String)

    public var errorDescription: String? {
        switch self {
        case .noSuchSession(let id): "There is no session \(id.printable)."
        case .changed: "The plan changed while it was open. Look at it again, then decide."
        case .notOpen(.applying): "This plan is being carried out right now."
        case .notOpen(let state): "This plan is already \(state.rawValue)."
        case .rules(let problems): "The rules file has a line macontrol does not understand, so nothing moves for agents: \(problems.joined(separator: "; "))"
        case .usage(let message): message
        }
    }
}

extension String {
    /// File names can hold control characters, and a terminal obeys them. Everything printed goes through here.
    public var printable: String {
        guard unicodeScalars.contains(where: { $0.properties.generalCategory == .control || $0.properties.generalCategory == .format }) else { return self }
        return String(String.UnicodeScalarView(unicodeScalars.map {
            $0.properties.generalCategory == .control || $0.properties.generalCategory == .format ? "\u{FFFD}" : $0
        }))
    }
}

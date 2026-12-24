import Cleaner
import Foundation
import MacontrolCore
import Safety
import ScanEngine

/// Makes plans, and carries out what was decided. `mctl`, the MCP server, the terminal UI and the app all go through it.
///
/// Two ways to move anything (docs/AGENT-ACCESS.md):
/// - `.agent`: only what the rules let an agent move alone, by default the catalog's Safe items.
/// - `.person`: what a person saw and approved. Only the app, the terminal UI and the phone question use it; no `mctl`
///   command or MCP tool takes an approval as an argument.
///
/// Always to the Trash, never through the administrator helper, never in hardcore mode.
public struct AgentService: Sendable {
    public let store: SessionStore
    public let cleaner: Cleaner
    public let engine: ScanEngine
    public let trash: TrashService
    public let rulesURL: URL
    let home: URL
    let refusal: @Sendable (URL) -> RefusalReason?
    let volume: @Sendable () -> VolumeSummary?

    public enum Decider: Sendable, Hashable {
        case agent
        /// A person, on the plan they saw.
        case person(seen: AgentSession)
    }

    public init(
        store: SessionStore = SessionStore(), cleaner: Cleaner, engine: ScanEngine = ScanEngine(), trash: TrashService = TrashService(),
        rulesURL: URL = AgentRules.defaultURL, home: URL = FileManager.default.homeDirectoryForCurrentUser,
        refusal: @escaping @Sendable (URL) -> RefusalReason? = { ProtectedPaths.refusal(for: $0) },
        volume: @escaping @Sendable () -> VolumeSummary? = { try? VolumeSummary.of(Here.startupDisk) }
    ) {
        self.store = store
        self.cleaner = cleaner
        self.engine = engine
        self.trash = trash
        self.rulesURL = rulesURL
        self.home = home
        self.refusal = refusal
        self.volume = volume
    }

    /// How often a plan that is being carried out says so: comparing big copies can take longer than the ten minutes after
    /// which it counts as abandoned (`AgentSession.isOpen`).
    var heartbeat = Duration.seconds(60)

    /// Read again for every decision, so an edit counts at once.
    public var rules: AgentRules { AgentRules.load(from: rulesURL, catalog: cleaner.catalog, home: home) }

    // MARK: Plans

    /// A path an agent wants in the plan, with its reason.
    public struct Proposal: Sendable, Hashable {
        public var url: URL
        public var reason: String?
        /// The file with the same bytes that stays.
        public var copyOf: URL?

        public init(url: URL, reason: String?, copyOf: URL? = nil) {
            self.url = url
            self.reason = reason
            self.copyOf = copyOf
        }
    }

    /// Everything the catalog finds, largest first.
    public func scanClean() async throws -> [CleanupItem] {
        var items: [CleanupItem] = []
        for try await item in cleaner.scan() { items.append(item) }
        return items.sorted { $0.measurement.allocated > $1.measurement.allocated }
    }

    /// A plan item for a catalog match. Checked only if an agent could move it alone: the rest waits for a person's tick.
    public func item(for found: CleanupItem, reason: String?, rules: AgentRules) -> AgentSession.Item {
        let verdict = found.skipReason.map { AgentRules.Verdict.never($0) }
            ?? rules.verdict(path: found.url.path, rule: found.rule.id, safety: found.rule.safety, caution: found.caution)
        return AgentSession.Item(
            path: found.url.path, identity: found.identity, bytes: found.measurement.allocated, rule: found.rule.id,
            ruleTitle: found.rule.title, safety: found.rule.safety, checked: verdict == .agent,
            card: AgentSession.ReasonCard(why: reason, effect: found.rule.note, recovery: Self.recovery),
            hold: verdict.words, isBlocked: verdict.isNever
        )
    }

    static let recovery = "Put it back from History until the \(Here.trash) is emptied."

    /// Plan items for paths an agent names. The catalog's rule wins where one matches; any other path needs a person.
    public func items(for proposals: [Proposal]) async throws -> [AgentSession.Item] {
        let rules = rules
        let known = Dictionary(
            try await cleaner.items(at: proposals.map(\.url)).map { ($0.key.path, $0.value) }, uniquingKeysWith: { first, _ in first }
        )
        let loose = await loose(proposals.compactMap(\.copyOf), rules: rules)
        var items: [AgentSession.Item] = []
        for proposal in proposals {
            let url = proposal.url
            let stays = try proposal.copyOf.map { copy in
                guard copy.path != url.path, FileIdentity(url: copy) != nil else { throw AgentError.usage("\(copy.path.printable) can't be the copy of \(url.path.printable) that stays.") }
                guard !TrashItem.isInTrash(copy.resolvingSymlinksInPath().path) else { throw AgentError.usage("\(copy.path.printable) is in the \(Here.trash), so it does not stay.") }
                guard !loose.contains(copy.path) else { throw AgentError.usage("\(copy.path.printable) lies where a cleanup can take it without asking, so it does not stay. Name another copy.") }
                return "\(copy.path) stays. macontrol compares the two, byte for byte, right before this one moves."
            }
            if let found = known[url.path] {
                var item = item(for: found, reason: proposal.reason, rules: rules)
                item.copyOf = proposal.copyOf?.path
                item.card.effect = stays ?? item.card.effect
                items.append(item)
                continue
            }
            guard let identity = FileIdentity(url: url) else { throw AgentError.usage("There is nothing at \(url.path.printable).") }
            let kind = ProjectLeftover.kind(at: url)
            let bytes = (try? await engine.measure(url).allocated) ?? 0
            let verdict = refusal(url).map { .never(Self.words($0)) } ?? rules.verdict(path: url.path, rule: nil, safety: .review)
            items.append(AgentSession.Item(
                path: url.path, identity: identity, bytes: bytes, rule: nil, ruleTitle: kind?.title, safety: .review, checked: false,
                card: AgentSession.ReasonCard(
                    why: proposal.reason,
                    effect: stays ?? kind?.effect ?? "macontrol does not know what this is, so it can't say what removing it changes.",
                    recovery: Self.recovery
                ), hold: verdict.words, isBlocked: verdict.isNever, copyOf: proposal.copyOf?.path
            ))
        }
        return items
    }

    /// Those of `copies` that an agent could take next, without asking anyone: in a cache, for example. None of them can be
    /// the file that stays.
    private func loose(_ copies: [URL], rules: AgentRules) async -> Set<String> {
        guard !copies.isEmpty else { return [] }
        let places = await cleaner.places { rules.verdict(path: $0.path, rule: $1.id, safety: $1.safety) == .agent }
        return Set(copies.filter { copy in
            sequence(first: copy.resolvingSymlinksInPath()) { $0.pathComponents.count > 1 ? $0.deletingLastPathComponent() : nil }
                .contains { FileIdentity(url: $0).map(places.contains) == true }
        }.map(\.path))
    }

    public func create(title: String, agent: String, items: [AgentSession.Item], spotlight: AgentSession.Spotlight? = nil) throws -> AgentSession {
        let volume = volume()
        let session = AgentSession(
            title: title, agent: agent, items: Self.unique(items), spotlight: spotlight, available: volume?.available, capacity: volume?.capacity
        )
        try store.save(session)
        return session
    }

    /// Adds to an open plan. A path already in it keeps the person's tick.
    public func add(_ items: [AgentSession.Item], to id: String) throws -> AgentSession {
        try store.update(id) { session in
            guard session.isOpen else { throw AgentError.notOpen(session.state) }
            session.items = Self.unique(session.items + items)
        }
    }

    private static func unique(_ items: [AgentSession.Item]) -> [AgentSession.Item] {
        var result: [AgentSession.Item] = [], places: [String: Int] = [:]
        for item in items {
            guard let place = places[item.path] else {
                places[item.path] = result.count
                result.append(item)
                continue
            }
            // The file that stays, named later. Dropped, the item would go without the comparison the agent counts on.
            guard item.copyOf != nil, result[place].status == .pending else { continue }
            (result[place].copyOf, result[place].card.effect) = (item.copyOf, item.card.effect)
        }
        return result.sorted { $0.bytes > $1.bytes }
    }

    /// Items to reach `target` bytes of free space, Safe ones first and largest first; then, unchecked, what a person
    /// could add. `missing` is what is still short after both.
    public func planToFree(_ target: UInt64) async throws -> (items: [AgentSession.Item], missing: UInt64) {
        let available = volume()?.available ?? 0
        guard target > available else { return ([], 0) }
        var needed = target - available
        let rules = rules
        let all = try await scanClean().map { item(for: $0, reason: nil, rules: rules) }
        var chosen: [AgentSession.Item] = []
        for item in all where item.checked && needed > 0 {
            chosen.append(item)
            needed -= min(needed, item.bytes)
        }
        for item in all where !item.checked && !item.isBlocked && needed > 0 {
            chosen.append(item)
            needed -= min(needed, item.bytes)
        }
        return (chosen, needed)
    }

    // MARK: Decisions

    /// Moves the checked items `decider` may move to the Trash. Each is judged again from the catalog, the rules and the
    /// disk; the file's own words about it count for nothing.
    @discardableResult
    public func apply(_ id: String, by decider: Decider) async throws -> AgentSession {
        let rules = rules
        guard rules.problems.isEmpty else { throw AgentError.rules(rules.problems) }
        var seen: AgentSession?
        if case .person(let plan) = decider { seen = plan }
        // Claims the plan, so two deciders never run it twice.
        let session = try store.update(id, seen: seen) { session in
            guard session.isOpen else { throw AgentError.notOpen(session.state) }
            session.state = .applying
        }
        let beat = Task {
            while true {
                try await Task.sleep(for: heartbeat)
                // One that fails, as on a full disk, must not be the last.
                _ = try? store.update(id) { _ in }
            }
        }
        // Waits for it: one that lands after the end makes the next approval look at a plan that changed.
        func endBeat() async {
            beat.cancel()
            _ = await beat.result
        }
        var report = TrashReport(batch: UUID(), outcomes: [])
        var held: [String: String] = [:]
        do {
            (report, held) = try await move(session, by: decider, rules: rules)
            await endBeat()
        } catch {
            await endBeat()
            _ = try? store.update(id) { $0.state = .waiting }
            throw error
        }
        let outcomes = Dictionary(report.outcomes.map(Self.read), uniquingKeysWith: { first, _ in first })
        let available = volume()?.available
        return try store.update(id) { session in
            for index in session.items.indices where session.items[index].status == .pending {
                let path = session.items[index].path
                if let outcome = outcomes[path] {
                    session.items[index].status = outcome.moved ? .inTrash : .notMoved
                    session.items[index].message = outcome.message
                } else if let reason = held[path] {
                    session.items[index].message = reason
                    // A person decided, so it is over for this item too; for an agent it stays open for a person.
                    if decider != .agent { session.items[index].status = .notMoved }
                }
            }
            if outcomes.values.contains(where: \.moved) { session.batches.append(report.batch) }
            session.availableAfter = available
            let open = session.pending.contains { !$0.isBlocked }
            session.state = decider == .agent && open ? .waiting : .done
        }
    }

    public func decline(_ id: String, seen: AgentSession) throws -> AgentSession {
        try store.update(id, seen: seen) { session in
            guard session.isOpen else { throw AgentError.notOpen(session.state) }
            session.state = .declined
        }
    }

    private func move(_ session: AgentSession, by decider: Decider, rules: AgentRules) async throws -> (TrashReport, [String: String]) {
        let chosen = session.chosen
        let known = Dictionary(
            try await cleaner.items(at: chosen.map(\.url)).map { ($0.key.path, $0.value) }, uniquingKeysWith: { first, _ in first }
        )
        var held: [String: String] = [:]
        var batch: [TrashItem] = []
        let loose = await loose(chosen.compactMap { $0.copyOf.map(URL.init(fileURLWithPath:)) }, rules: rules)
        for item in chosen {
            let found = known[item.path]
            // An item without an identity could be anything by now.
            guard let identity = item.identity else { held[item.path] = "It was never checked"; continue }
            if let reason = found?.skipReason { held[item.path] = reason; continue }
            if let copy = item.copyOf, loose.contains(copy) { held[item.path] = "\(copy), which was to stay, lies where a cleanup can take it"; continue }
            let verdict = rules.verdict(path: item.path, rule: found?.rule.id, safety: found?.rule.safety ?? .review, caution: found?.caution)
            switch verdict {
            case .never(let reason): held[item.path] = reason
            case .person(let reason) where decider == .agent: held[item.path] = reason
            case .person, .agent:
                batch.append(TrashItem(url: item.url, expectedIdentity: identity, allocated: found?.measurement.allocated ?? item.bytes, requiresCopy: item.copyOf.map { URL(fileURLWithPath: $0) }))
            }
        }
        guard !batch.isEmpty else { return (TrashReport(batch: UUID(), outcomes: []), held) }
        let reasons = Dictionary(
            chosen.map { ($0.url, $0.card.why ?? $0.ruleTitle ?? "") }.filter { !$0.1.isEmpty }, uniquingKeysWith: { first, _ in first }
        )
        return (await trash.remove(batch, mode: .trash, origin: RemovalOrigin(agent: session.agent, reasons: reasons)), held)
    }

    private static func read(_ outcome: TrashOutcome) -> (String, (moved: Bool, message: String?)) {
        switch outcome {
        case .trashed(let url, _), .deleted(let url): (url.path, (true, nil))
        case .refused(let url, let reason): (url.path, (false, words(reason)))
        case .failed(let url, let message): (url.path, (false, message))
        }
    }

    /// Short reasons for sessions and `mctl`; the app's sheets keep their own longer sentences.
    static func words(_ reason: RefusalReason) -> String {
        switch reason {
        case .protectedLocation(let place): "macontrol never removes \(place)"
        case .systemProtected: "Protected by \(Here.system)"
        case .locked: "Locked in \(Here.fileManager)"
        case .holdsLocked(let item): "Holds \(item), which is locked in \(Here.fileManager)"
        case .identityChanged: "It changed since the plan was made"
        case .missing: "Already gone"
        case .needsCloudConfirmation: "In \(Here.cloud): remove it in \(Here.fileManager), since it goes from every device"
        case .needsAdministrator: "Needs an administrator: remove it in the app"
        case .notImplemented: "Not available here"
        }
    }
}

extension AgentRules.Verdict {
    /// Why an agent can't move it alone; nil when it can.
    public var words: String? {
        switch self {
        case .agent: nil
        case .person(let reason), .never(let reason): reason
        }
    }

    /// Not even a person can approve it here.
    var isNever: Bool {
        if case .never = self { true } else { false }
    }
}

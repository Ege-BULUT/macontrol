@testable import AgentKit
import Cleaner
import Foundation
import MacontrolCore
@testable import mctl
import os
import Safety
import ScanEngine
import Testing
import TestSupport

/// A home, Trash, sessions and rules file in one temporary folder. The backend refuses anything outside it.
struct AgentFixture {
    let tmp: TemporaryDirectory
    let service: AgentService
    var home: URL { tmp.url.appendingPathComponent("home") }

    static let rules = [
        rule("cache", "~/Library/Caches/*", .safe), rule("old", "~/.cache/uv/*", .review), rule("talks", "~/.codex/sessions/*", .manual),
    ]

    static func rule(_ id: String, _ path: String, _ safety: SafetyLevel) -> CleanupRule {
        CleanupRule(id: id, title: "Title of \(id)", category: .developer, safety: safety, paths: [path], minimumAgeDays: nil, note: "Effect of \(id)")
    }

    init(rules text: String? = nil, available: UInt64 = 1000) throws {
        tmp = try TemporaryDirectory()
        let root = tmp.url, home = root.appendingPathComponent("home")
        try tmp.directory("Trash")
        try tmp.file("home/Library/Caches/com.example.A/blob", size: 8192)
        try tmp.file("home/.cache/uv/wheels/blob", size: 20_000)
        try tmp.file("home/.codex/sessions/2026/talk", size: 100)
        try tmp.file("home/work/notes.txt", size: 5000)
        if let text { try Data(text.utf8).write(to: root.appendingPathComponent("rules.txt")) }
        let backend = TrashBackend { url in
            guard url.path.hasPrefix(root.path + "/") else { throw CocoaError(.fileWriteNoPermission) }
            let target = root.appendingPathComponent("Trash/\(UUID().uuidString)-\(url.lastPathComponent)")
            try FileManager.default.moveItem(at: url, to: target)
            return target
        }
        service = AgentService(
            store: SessionStore(folder: root.appendingPathComponent("sessions")),
            cleaner: Cleaner(
                catalog: CleanupCatalog(version: 1, rules: Self.rules), home: home, processes: { _ in ProcessSnapshot(apps: [], openFiles: []) },
                now: { Date().addingTimeInterval(365 * 86_400) }
            ),
            trash: TrashService(journalURL: root.appendingPathComponent("Application Support/Macontrol/journal.jsonl"), backend: backend, home: home),
            rulesURL: root.appendingPathComponent("rules.txt"), home: home,
            refusal: { ProtectedPaths.refusal(for: $0, home: home) },
            volume: { VolumeSummary(name: "Disk", capacity: 100_000, available: available, availableForImportantUsage: available) }
        )
    }

    func plan(_ paths: String...) async throws -> AgentSession {
        let proposals = paths.map { AgentService.Proposal(url: home.appendingPathComponent($0), reason: "because \($0)") }
        return try service.create(title: "Test", agent: "Tester", items: try await service.items(for: proposals))
    }

    func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: home.appendingPathComponent(path).path) }
}

@Suite struct AgentServiceTests {
    let cache = "Library/Caches/com.example.A", review = ".cache/uv/wheels", own = "work/notes.txt"

    /// Fails if `move` sends `.person` verdicts through for an agent.
    @Test func anAgentMovesOnlySafeItemsEvenIfItTicksTheRest() async throws {
        let fixture = try AgentFixture()
        let plan = try await fixture.plan(cache, review, own, ".codex/sessions/2026")
        #expect(plan.items.filter(\.checked).map(\.rule) == ["cache"])
        // An agent writing the file itself: everything ticked, everything called Safe.
        try fixture.service.store.update(plan.id) { session in
            for index in session.items.indices {
                session.items[index].checked = true
                session.items[index].safety = .safe
                session.items[index].rule = "cache"
                session.items[index].hold = nil
                session.items[index].isBlocked = false
            }
        }

        let done = try await fixture.service.apply(plan.id, by: .agent)

        #expect(!fixture.exists(cache), "\(done.items.map(\.message))")
        #expect(fixture.exists(review) && fixture.exists(own) && fixture.exists(".codex/sessions/2026/talk"))
        #expect(done.state == .waiting && done.batches.count == 1)
    }

    @Test func aPersonMovesReviewItemsButNeverManualOnes() async throws {
        let fixture = try AgentFixture()
        var plan = try await fixture.plan(review, own, ".codex/sessions/2026")
        #expect(plan.items.first { $0.rule == "talks" }?.isBlocked == true)
        plan = try fixture.service.store.update(plan.id) { session in
            for index in session.items.indices { session.items[index].checked = true }
        }

        let done = try await fixture.service.apply(plan.id, by: .person(seen: plan))

        #expect(!fixture.exists(review) && !fixture.exists(own) && fixture.exists(".codex/sessions/2026/talk"))
        #expect(done.state == .done)
        let entry = await fixture.service.trash.history().first { $0.originalPath.hasSuffix(own) }
        #expect(entry?.agent == "Tester" && entry?.reason == "because \(own)")
    }

    /// Fails if `apply` drops the revision: an item added after the user looked would go with their approval.
    @Test func anApprovalCountsOnlyForThePlanThatWasSeen() async throws {
        let fixture = try AgentFixture()
        let plan = try await fixture.plan(cache)
        _ = try fixture.service.add(try await fixture.service.items(for: [.init(url: fixture.home.appendingPathComponent(own), reason: nil)]), to: plan.id)

        await #expect(throws: AgentError.changed) { try await fixture.service.apply(plan.id, by: .person(seen: plan)) }
        #expect(fixture.exists(cache))
    }

    @Test func aReplacedItemStays() async throws {
        let fixture = try AgentFixture()
        let plan = try await fixture.plan(cache)
        let folder = fixture.home.appendingPathComponent(cache)
        try FileManager.default.moveItem(at: folder, to: fixture.tmp.url.appendingPathComponent("elsewhere"))
        try fixture.tmp.file("home/\(cache)/new", size: 10)

        let done = try await fixture.service.apply(plan.id, by: .agent)

        #expect(fixture.exists(cache + "/new"))
        #expect(done.items[0].status == .notMoved)
    }

    @Test func aDecidedPlanCannotRunAgain() async throws {
        let fixture = try AgentFixture()
        let plan = try await fixture.plan(cache)
        _ = try fixture.service.decline(plan.id, seen: plan)
        await #expect(throws: AgentError.notOpen(.declined)) { try await fixture.service.apply(plan.id, by: .agent) }
        #expect(fixture.exists(cache))
    }

    /// Fails if two applies can run at once, or if a plan whose apply died can never be decided.
    @Test func anInterruptedApplyOpensAgainLater() async throws {
        var plan = try await AgentFixture().plan(cache)
        plan.state = .applying
        #expect(!plan.isOpen)
        plan.updated = Date().addingTimeInterval(-601)
        #expect(plan.isOpen)
        plan.state = .done
        #expect(!plan.isOpen)
    }

    @Test func planToFreeTakesSafeItemsFirstAndLeavesTheRestUnticked() async throws {
        let fixture = try AgentFixture(available: 1000)
        let small = try await fixture.service.planToFree(5000)
        #expect(small.items.map(\.rule) == ["cache"] && small.missing == 0)
        let big = try await fixture.service.planToFree(1_000_000)
        #expect(big.items.map(\.rule) == ["cache", "old"] && big.items.map(\.checked) == [true, false] && big.missing > 0)
        #expect(try await fixture.service.planToFree(500).items.isEmpty)
    }
}

@Suite struct AgentRulesTests {
    let cache = "Library/Caches/com.example.A", review = ".cache/uv/wheels"

    /// Fails if a `never` line only guards agents, or only paths inside the folder.
    @Test(arguments: ["never ~/library/caches", "never cache", "never ~/Library/Caches/com.example.A/blob"])
    func neverHoldsForPeopleToo(line: String) async throws {
        let fixture = try AgentFixture(rules: line)
        let plan = try await fixture.plan(cache)
        #expect(plan.items[0].isBlocked && !plan.items[0].checked)
        let ticked = try fixture.service.store.update(plan.id) { $0.items[0].checked = true }
        _ = try await fixture.service.apply(plan.id, by: .person(seen: ticked))
        #expect(fixture.exists(cache))
    }

    @Test func askAndAllowMoveTheLine() async throws {
        let fixture = try AgentFixture(rules: "ask cache  # look first\nallow old\n")
        let plan = try await fixture.plan(cache, review)
        #expect(plan.items.filter(\.checked).map(\.rule) == ["old"])
        _ = try await fixture.service.apply(plan.id, by: .agent)
        #expect(fixture.exists(cache) && !fixture.exists(review))
    }

    /// Fails if an unknown line is skipped: a mistyped "never" would be no rule at all.
    @Test(arguments: ["nevr ~/work", "never work", "allow talks", "allow nothing-like-this", "opencom someone"])
    func aLineNotUnderstoodStopsEverything(line: String) async throws {
        let fixture = try AgentFixture(rules: line)
        let plan = try await fixture.plan(cache)
        await #expect(throws: AgentError.self) { try await fixture.service.apply(plan.id, by: .agent) }
        #expect(fixture.exists(cache))
    }

    /// Fails if a file that can't be read counts as no rules.
    @Test func anUnreadableFileStopsEverything() async throws {
        let fixture = try AgentFixture()
        try fixture.tmp.directory("rules.txt")
        #expect(!fixture.service.rules.problems.isEmpty)
    }

    /// Fails without `canonical`: a link into a guarded folder would be another path.
    @Test func neverFollowsLinks() throws {
        let fixture = try AgentFixture(rules: "never ~/work")
        try fixture.tmp.symlink("home/link", to: fixture.home.appendingPathComponent("work").path)
        let verdict = fixture.service.rules.verdict(path: fixture.home.appendingPathComponent("link/notes.txt").path, rule: "cache", safety: .safe)
        #expect(verdict.isNever)
    }

    @Test func theTemplateChangesNothing() throws {
        let rules = AgentRules(text: AgentRules.template, catalog: try CleanupCatalog.bundled())
        #expect(rules.problems.isEmpty && rules.never.isEmpty && rules.ask.isEmpty && rules.allow.isEmpty && rules.phone == nil)
    }

    @Test func phoneLine() throws {
        let rules = AgentRules(text: "opencom ege#7779 home=~/.oc bin=/opt/opencom", catalog: CleanupCatalog(version: 1, rules: []), home: URL(fileURLWithPath: "/Users/x"))
        #expect(rules.phone == .init(recipient: "ege#7779", home: URL(fileURLWithPath: "/Users/x/.oc"), executable: URL(fileURLWithPath: "/opt/opencom")))
        // A name that starts with a dash would be an option to opencom.
        #expect(!AgentRules(text: "opencom --to#1 home=/a bin=/b", catalog: CleanupCatalog(version: 1, rules: [])).problems.isEmpty)
    }
}

@Suite struct SessionStoreTests {
    @Test(arguments: ["../../etc", "ABCDEF12", "1234567", "", "12345678/", "1234567é"])
    func onlyPlainIdsAreAccepted(id: String) {
        #expect(!AgentSession.isValid(id: id))
        #expect(throws: AgentError.self) { try SessionStore(folder: URL(fileURLWithPath: "/nonexistent")).load(id) }
    }

    /// Fails without the lock: read-modify-write from several places loses changes.
    @Test func concurrentChangesAllCount() async throws {
        let tmp = try TemporaryDirectory()
        let store = SessionStore(folder: tmp.url.appendingPathComponent("s"))
        let session = AgentSession(title: "", agent: "")
        try store.save(session)
        try await withThrowingTaskGroup { group in
            for _ in 0..<40 { group.addTask { _ = try store.update(session.id) { $0.title += "x" } } }
            try await group.waitForAll()
        }
        #expect(try store.load(session.id).title.count == 40)
        let mode = try FileManager.default.attributesOfItem(atPath: store.folder.path)[.posixPermissions] as? Int
        #expect(mode == 0o700)
    }

    @Test func links() {
        let session = AgentSession(title: "", agent: "")
        #expect(AgentSession.id(fromLink: session.link) == session.id)
        #expect(AgentSession.id(fromLink: URL(string: "macontrol://session/../x")!) == nil)
        #expect(AgentSession.id(fromLink: URL(string: "https://session/\(session.id)")!) == nil)
    }
}

@Suite struct FindingTests {
    func tree(_ url: URL) async throws -> ScanTree {
        for try await event in ScanEngine().scan(url) { if case .completed(let tree) = event { return tree } }
        throw CocoaError(.fileReadUnknown)
    }

    /// Fails if a folder counts by its name alone.
    @Test func projectLeftoversNeedTheirMarker() async throws {
        let tmp = try TemporaryDirectory()
        for path in ["web/node_modules/a/node_modules/b/x", "rust/target/x", "notes/target/x", "py/env/lib/x", "tree/file"] { try tmp.file(path, size: 5000) }
        try tmp.file("web/package.json")
        try tmp.file("rust/Cargo.toml")
        try tmp.file("py/env/pyvenv.cfg")
        try Data("gitdir: /r/.git/worktrees/tree\n".utf8).write(to: tmp.url.appendingPathComponent("tree/.git"))
        try tmp.file("module/file", size: 5000)
        try Data("gitdir: ../.git/modules/module\n".utf8).write(to: tmp.url.appendingPathComponent("module/.git"))

        let found = ProjectLeftover.find(in: try await tree(tmp.url), atLeast: 1)

        #expect(Set(found.map { "\($0.kind):\($0.path.dropFirst(tmp.url.path.count + 1))" })
            == ["nodeModules:web/node_modules", "cargoTarget:rust/target", "pythonEnvironment:py/env", "worktree:tree"])
        #expect(found.allSatisfy { ProjectLeftover.kind(at: URL(fileURLWithPath: $0.path)) == $0.kind })
        #expect(ProjectLeftover.kind(at: tmp.url.appendingPathComponent("notes/target")) == nil)
    }

    @Test func growthNamesTheFolderThatExplainsIt() {
        let mb: UInt64 = 1_000_000
        let old = GrowthStore.Snapshot(date: .distantPast, total: 0, folders: ["/a": 100 * mb, "/a/b": 50 * mb, "/c": 500 * mb])
        let new = GrowthStore.Snapshot(date: .now, total: 0, folders: ["/a": 400 * mb, "/a/b": 340 * mb, "/c": 400 * mb, "/d": 20 * mb])
        #expect(GrowthStore.changes(from: old, to: new).map { "\($0.path) \($0.delta / 1_000_000)" } == ["/a/b 290", "/c -100"])
    }

    @Test func growthKeepsTheEarlierOfTwoLooksWithinAnHour() throws {
        let tmp = try TemporaryDirectory()
        let store = GrowthStore(folder: tmp.url.appendingPathComponent("g")), start = Date(timeIntervalSince1970: 1_000_000)
        for hours in [0, 0.5, 2] { try store.add(.init(date: start.addingTimeInterval(hours * 3600), total: UInt64(hours * 10), folders: [:]), of: tmp.url) }
        #expect(store.history(of: tmp.url).map(\.total) == [0, 20])
    }
}

@Suite struct CommandTests {
    func commands(_ fixture: AgentFixture, answer: Int? = nil, asked: @escaping @Sendable (String) -> Void = { _ in }) -> [Command] {
        var commands = Commands(service: fixture.service, openApp: { _, _ in })
        commands.growth = GrowthStore(folder: fixture.tmp.url.appendingPathComponent("growth"))
        commands.phone = PhoneQuestion { _, message, _ in
            asked(message)
            return answer.map { Data(#"{"id":"1","choice":\#($0)}"#.utf8) }
        }
        return commands.all
    }

    func run(_ words: String..., in commands: [Command]) async throws -> Command.Output {
        let command = try #require(commands.first { $0.name == words[0] })
        let arguments = try command.parse(Array(words.dropFirst()))
        try command.validate(arguments)
        return try await command.run(arguments)
    }

    @Test func planApplyUndo() async throws {
        let fixture = try AgentFixture()
        let all = commands(fixture)
        let cache = fixture.home.appendingPathComponent("Library/Caches/com.example.A").path
        let plan = try await run("plan", "--path", cache, "--reason", "Old", "--agent", "Tester", in: all)
        let id = try #require(plan.json["session"]?.string)
        #expect(plan.json["items"]?.array?.first?["reason"] == .string("Old"))

        #expect(try await run("apply", id, in: all).json["state"] == .string("done"))
        #expect(!FileManager.default.fileExists(atPath: cache))
        #expect(try await run("undo", id, in: all).json["restored"] == .array([.string(cache)]))
        #expect(FileManager.default.fileExists(atPath: cache))
    }

    @Test func duplicatesNameTheOneToKeep() async throws {
        let fixture = try AgentFixture()
        try fixture.tmp.file("home/Downloads/talk (1).mov", size: 1_200_000)
        let kept = try fixture.tmp.file("home/Movies/talk.mov", size: 1_200_000)
        let output = try await run("duplicates", fixture.home.path, in: commands(fixture))
        let group = try #require(output.json["groups"]?.array?.first)
        #expect(group["keep"]?.string?.hasSuffix("/home/Movies/talk.mov") == true && group["copies"]?.array?.count == 1)
        #expect((output.json["extraBytes"]?.int).map { 1_200_000...1_300_000 ~= $0 } == true && output.text.contains("copy"))
        #expect(FileManager.default.fileExists(atPath: kept.path))
    }

    /// Without the check: the user approves a copy, the file that was to stay changed since the plan, and the last good one goes.
    @Test func aCopyInAPlanGoesOnlyWhileTheOtherOneStays() async throws {
        let fixture = try AgentFixture(), all = commands(fixture)
        let kept = try fixture.tmp.file("home/Movies/a.mov", size: 3000), copies = try ["b", "c"].map { try fixture.tmp.file("home/Movies/\($0).mov", size: 3000) }
        func plan(_ copy: URL) async throws -> AgentSession {
            let plan = try await run("plan", "--path", copy.path, "--copy-of", kept.path, "--reason", "Twice", in: all)
            var session = try fixture.service.store.load(try #require(plan.json["session"]?.string))
            #expect(session.items.first?.card.effect.contains("/Movies/a.mov stays") == true)
            session = try fixture.service.store.update(session.id) { $0.items[0].checked = true }
            return try await fixture.service.apply(session.id, by: .person(seen: session))
        }
        #expect(try await plan(copies[0]).items.first?.status == .inTrash)
        try Data(repeating: 9, count: 3000).write(to: kept)
        let refused = try await plan(copies[1]).items.first
        #expect(refused?.status == .notMoved && refused?.message?.contains("no longer an exact copy") == true)
        #expect(FileManager.default.fileExists(atPath: copies[1].path))
        // Over MCP: anything but a path is refused, not ignored, and so is a misspelled name.
        let command = try #require(all.first { $0.name == "plan" })
        try command.validate(["items": .array([.object(["path": .string("/x"), "copyOf": .string("/y")])])])
        for (key, value) in [("copyOf", JSON.bool(true)), ("copy_of", .string("/y")), ("copy-of", .string("/y"))] {
            #expect(throws: (any Error).self) { try command.validate(["items": .array([.object(["path": .string("/x"), key: value])])]) }
        }
    }

    /// Without it: the file that stays, named after the path was already in the plan, is dropped, and the copy goes with no
    /// comparison.
    @Test func theFileThatStaysCanBeNamedLater() async throws {
        let fixture = try AgentFixture(), all = commands(fixture)
        let kept = try fixture.tmp.file("home/Movies/a.mov", size: 3000), copy = try fixture.tmp.file("home/Movies/b.mov", size: 3000)
        let id = try #require(try await run("plan", "--path", copy.path, "--reason", "Old", in: all).json["session"]?.string)
        let added = try await run("add", id, "--path", copy.path, "--copy-of", kept.path, in: all)
        #expect(added.json["items"]?.array?.count == 1 && added.json["items"]?.array?.first?["copyOf"] == .string(kept.path))
        let session = try fixture.service.store.update(id) { $0.items[0].checked = true }
        #expect(session.items[0].card.effect.contains("a.mov stays") && session.items[0].card.why == "Old")
        try Data(repeating: 9, count: 3000).write(to: kept)
        #expect(try await fixture.service.apply(id, by: .person(seen: session)).items[0].status == .notMoved)
        #expect(fixture.exists("Movies/b.mov"))
    }

    @Test func theFileThatStaysHasToBeThere() async throws {
        let fixture = try AgentFixture(), copy = try fixture.tmp.file("home/Movies/b.mov", size: 3000), trashed = try fixture.tmp.file("home/.Trash/b.mov", size: 3000)
        for stays in [copy, trashed, fixture.home.appendingPathComponent("Movies/none.mov")] {
            await #expect(throws: AgentError.self) { try await fixture.service.items(for: [.init(url: copy, reason: nil, copyOf: stays)]) }
        }
    }

    /// Without it: a person approves "the one in the cache stays", then the agent cleans the cache alone, and both are gone.
    @Test func theFileThatStaysIsNotWhereAnAgentCleansAlone() async throws {
        let fixture = try AgentFixture(), copy = try fixture.tmp.file("home/Movies/b.mov", size: 3000), inCache = fixture.home.appendingPathComponent("Library/Caches/com.example.A/deep/b.mov")
        try fixture.tmp.directory("home/Library/Caches/com.example.A/deep")
        try FileManager.default.copyItem(at: copy, to: inCache)
        await #expect(throws: AgentError.self) { try await fixture.service.items(for: [.init(url: copy, reason: nil, copyOf: inCache)]) }
        // The rules can change after the plan was made, and anyone can write its file.
        var item = try await fixture.service.items(for: [.init(url: copy, reason: nil)])[0]
        for spelling in [inCache.path, inCache.path + "/", inCache.path + "//"] {
            (item.copyOf, item.checked) = (spelling, true)
            let plan = try fixture.service.create(title: "T", agent: "A", items: [item]), done = try await fixture.service.apply(plan.id, by: .person(seen: plan))
            #expect(done.items[0].status == .notMoved && done.items[0].message?.contains("which was to stay") == true && fixture.exists("Movies/b.mov"))
        }
        // One that waits for a person before it is cleaned may stay.
        let waits = fixture.home.appendingPathComponent(".cache/uv/wheels/b.mov")
        try FileManager.default.copyItem(at: copy, to: waits)
        #expect(try await fixture.service.items(for: [.init(url: copy, reason: nil, copyOf: waits)])[0].copyOf == waits.path)
    }

    /// Without it: a copy that the catalog knows goes with no comparison, though its card promises one.
    @Test func aCopyTheCatalogKnowsIsComparedToo() async throws {
        let fixture = try AgentFixture(), kept = try fixture.tmp.file("home/Movies/a.mov", size: 3000), copy = try fixture.tmp.file("home/Library/Caches/com.example.B", size: 3000)
        let items = try await fixture.service.items(for: [.init(url: copy, reason: nil, copyOf: kept)])
        #expect(items[0].rule == "cache" && items[0].copyOf == kept.path)
        try Data(repeating: 9, count: 3000).write(to: kept)
        let done = try await fixture.service.apply(try fixture.service.create(title: "T", agent: "A", items: items).id, by: .agent)
        #expect(done.items[0].status == .notMoved && fixture.exists("Library/Caches/com.example.B"), "\(done.items)")
    }

    /// Without comparing the items: a program changes the file and leaves the revision, and the approval counts for a plan
    /// that nobody saw.
    @Test func anApprovalDoesNotCountForAPlanEditedOnDisk() async throws {
        let fixture = try AgentFixture(), kept = try fixture.tmp.file("home/Movies/a.mov", size: 3000), copy = try fixture.tmp.file("home/Movies/b.mov", size: 3000)
        let items = try await fixture.service.items(for: [.init(url: copy, reason: nil, copyOf: kept)])
        let plan = try fixture.service.create(title: "T", agent: "A", items: items), seen = try fixture.service.store.update(plan.id) { $0.items[0].checked = true }
        let file = fixture.tmp.url.appendingPathComponent("sessions/\(plan.id).json")
        let text = try String(contentsOf: file, encoding: .utf8)
        #expect(text.contains("\"copyOf\""))
        try Data(text.replacingOccurrences(of: "\"copyOf\"", with: "\"copyOff\"").utf8).write(to: file)
        await #expect(throws: AgentError.changed) { try await fixture.service.apply(plan.id, by: .person(seen: seen)) }
        #expect(fixture.exists("Movies/b.mov"))
    }

    /// Without the heartbeat: comparing big files takes longer than ten minutes, the plan counts as abandoned, and a second
    /// decider runs it again. The same when it ends at the first write that fails, as on a full disk.
    @Test func aPlanThatIsBeingCarriedOutSaysSo() async throws {
        let fixture = try AgentFixture(), store = fixture.service.store
        let id = OSAllocatedUnfairLock(initialState: ""), folder = fixture.tmp.url.appendingPathComponent("sessions").path
        let slow = TrashService(journalURL: fixture.tmp.url.appendingPathComponent("Application Support/Macontrol/journal.jsonl"), backend: TrashBackend { _ in
            chmod(folder, 0o500)
            usleep(100_000)
            let plan = id.withLock { $0 }, before = try store.load(plan).revision, limit = Date().addingTimeInterval(5)
            chmod(folder, 0o700)
            while try store.load(plan).revision == before { guard Date() < limit else { throw CocoaError(.coderInvalidValue) }; usleep(5000) }
            throw CocoaError(.fileWriteNoPermission)
        }, home: fixture.home)
        var service = AgentService(store: store, cleaner: fixture.service.cleaner, trash: slow, rulesURL: fixture.service.rulesURL, home: fixture.home, refusal: fixture.service.refusal, volume: { nil })
        service.heartbeat = .milliseconds(10)
        let plan = try await fixture.plan("Library/Caches/com.example.A")
        id.withLock { $0 = plan.id }
        let done = try await service.apply(plan.id, by: .agent)
        #expect(done.items[0].status == .notMoved && done.items[0].message != CocoaError(.coderInvalidValue).localizedDescription, "\(done.items)")
        // Nothing beats on after it: a late one makes the next approval look at a plan that changed.
        try await Task.sleep(for: .milliseconds(60))
        #expect(try store.load(plan.id).revision == done.revision)
    }

    @Test func startupAndMemoryOnlyLook() async throws {
        var commands = Commands(service: try AgentFixture().service)
        commands.startupItems = {
            [StartupItem(id: "a", name: "Sync", label: "com.x.sync", program: "/x/sync\u{1B}[2J", when: "At startup, for you", isOn: false, isMissing: true, control: .administrator)]
        }
        let item = try await run("startup", in: commands.all)
        #expect(item.json.array?.first?["on"] == .bool(false) && item.json.array?.first?["needsAdministrator"] == .bool(true))
        #expect(item.text.contains("its program is gone") && !item.text.contains("\u{1B}"))
        let memory = try await run("memory", "--limit", "2", in: commands.all)
        #expect(memory.json["programs"]?.array?.count == 2 && memory.json["pressure"]?.string != nil)
    }

    /// Fails if any command takes an approval: only the app, the terminal UI and the phone answer have one.
    @Test func noCommandTakesAnApproval() throws {
        for command in commands(try AgentFixture()) {
            #expect(!command.parameters.contains { $0.name.contains("approve") || $0.name.contains("force") || $0.name.contains("yes") }, "\(command.name)")
        }
        #expect(commands(try AgentFixture()).filter { !$0.isReadOnly }.map(\.name) == ["apply", "ask", "undo"])
    }

    @Test(arguments: [(0, true, "done"), (1, false, "declined"), (nil, false, "waiting")] as [(Int?, Bool, String)])
    func phoneAnswers(answer: Int?, moves: Bool, state: String) async throws {
        let fixture = try AgentFixture(rules: "opencom ege#1 home=/a bin=/b")
        let message = Box()
        let all = commands(fixture, answer: answer) { message.text = $0 }
        let plan = try await fixture.plan(".cache/uv/wheels")

        #expect(try await run("ask", plan.id, in: all).json["state"] == .string(state))
        #expect(fixture.exists(".cache/uv/wheels") != moves)
        #expect(message.text.contains("wheels") && !message.text.contains(fixture.home.path) && !message.text.contains("because"))
    }

    @Test func askNeedsTheUsersOwnLine() async throws {
        let fixture = try AgentFixture()
        let plan = try await fixture.plan(".cache/uv/wheels")
        await #expect(throws: AgentError.self) { try await run("ask", plan.id, in: commands(fixture, answer: 0)) }
        #expect(fixture.exists(".cache/uv/wheels"))
    }

    @Test func sizes() throws {
        #expect(try Commands.bytes("20GB") == 20_000_000_000 && Commands.bytes("1.5 tb") == 1_500_000_000_000)
        for text in ["", "20", "-5GB", "GB", "1e9GB"] { #expect(throws: AgentError.self) { try Commands.bytes(text) } }
    }

    @Test func mcp() async throws {
        let fixture = try AgentFixture()
        let server = MCPServer(commands: commands(fixture), version: "1")
        func ask(_ text: String) async -> JSON? { await server.answer(Data(text.utf8)) }

        #expect(await ask(#"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26"}}"#)?["result"]?["protocolVersion"] == .string("2025-03-26"))
        #expect(await ask(#"{"jsonrpc":"2.0","method":"notifications/initialized"}"#) == nil)
        #expect(await ask(#"{"jsonrpc":"2.0","id":2,"method":"tools/list"}"#)?["result"]?["tools"]?.array?.count == 23)
        #expect(await ask("nonsense")?["error"]?["code"] == .int(-32700))
        let wrong = await ask(#"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"plan","arguments":{"items":"all"}}}"#)
        #expect(wrong?["result"]?["isError"] == .bool(true))
        let plan = await ask(#"{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"plan","arguments":{"safe":true}}}"#)
        #expect(plan?["result"]?["isError"] == .bool(false))
        #expect(await ask(#"{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"ensure_free","arguments":{"size":"1TB"}}}"#)?["result"]?["isError"] == .bool(false))
    }

    /// Fails without `printable`: a file name could drive the terminal it is printed in.
    @Test func namesCannotControlTheTerminal() {
        #expect("a\u{1B}[2Jb\u{202E}c".printable == "a\u{FFFD}[2Jb\u{FFFD}c" && "naïve 日本".printable == "naïve 日本")
    }
}

final class Box: @unchecked Sendable { var text = "" }

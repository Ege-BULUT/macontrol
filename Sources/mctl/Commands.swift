import AgentKit
import AppKit
import Cleaner
import Foundation
import MacontrolCore
import Safety
import ScanEngine
import Uninstaller

/// Every command. `service` is the real one in `main.swift`; tests hand in one that lives in a temporary folder.
struct Commands: Sendable {
    let service: AgentService
    var uninstaller: @Sendable () -> Uninstaller = { Uninstaller(engine: ScanEngine(), trash: TrashService()) }
    var growth = GrowthStore()
    var phone = PhoneQuestion()
    /// Opens a session in the app. Nil when no app that knows sessions is around.
    var openApp: @Sendable (AgentSession, _ inBackground: Bool) async throws -> Void = Self.openInApp

    private typealias Parameter = Command.Parameter
    private typealias Output = Command.Output

    private static let agentName = Command.Parameter(name: "agent", help: "Your name, shown to the user and in History, such as \"Claude Code\"")

    var all: [Command] {
        [status, scan, clean, projects, apps, leftovers, grew, plan, add, freeUp, sessions, session, show, spotlight, wait, apply, ask, undo, history, rules]
    }

    // MARK: Looking

    private var status: Command {
        Command(name: "status", summary: "Free space, and whether macontrol can read everything. Start here.") { _ in
            let volume = try VolumeSummary.of(URL(fileURLWithPath: "/System/Volumes/Data"))
            let access = FullDiskAccess.probe()
            let isLimited = access != .granted
            var text = "\(volume.available.formattedBytes) free of \(volume.capacity.formattedBytes)"
            if volume.purgeable > 0 { text += "; macOS can free about \(volume.purgeable.formattedBytes) more by itself" }
            if isLimited { text += "\nFull Disk Access is off for this terminal, so some folders can't be read and sizes are lower bounds." }
            return Output(json: .object([
                "available": .bytes(volume.available), "capacity": .bytes(volume.capacity), "purgeable": .bytes(volume.purgeable),
                "fullDiskAccess": .bool(!isLimited),
            ]), text: text)
        }
    }

    private var scan: Command {
        Command(name: "scan", summary: "The biggest things in a folder, one level at a time. Sizes are on-disk bytes, hard links counted once.", parameters: [
            Parameter(name: "folder", help: "Folder to scan (default: your home)", isPositional: true),
            Parameter(name: "limit", kind: .int, help: "How many to list (default 20)"),
            Parameter(name: "depth", kind: .int, help: "Levels to open, 1 to 5 (default 1)"),
        ]) { arguments in
            let tree = try await tree(arguments["folder"]?.string)
            let limit = max(1, arguments["limit"]?.int ?? 20)
            let depth = min(max(arguments["depth"]?.int ?? 1, 1), 5)
            var rows: [(path: String, bytes: UInt64, isFolder: Bool, notes: [String])] = []
            var level = [ScanTree.root]
            for _ in 0..<depth {
                level = level.flatMap(tree.children(of:))
                // Only what can still make the list goes deeper.
                level = Array(level.sorted { tree.allocatedSize(of: $0) > tree.allocatedSize(of: $1) }.prefix(limit * 4))
                rows += level.map { node in
                    let flags = tree.flags(of: node)
                    var notes: [String] = []
                    if !flags.isDisjoint(with: [.unreadable, .incomplete]) { notes.append("not fully scanned") }
                    if flags.contains(.systemProtected) { notes.append("protected by macOS") }
                    if flags.contains(.mountPoint) { notes.append("another volume, not counted") }
                    return (tree.url(of: node).path, tree.allocatedSize(of: node), flags.contains(.directory), notes)
                }
            }
            rows = Array(rows.sorted { $0.bytes > $1.bytes }.prefix(limit))
            let total = tree.allocatedSize(of: ScanTree.root)
            return Output(
                json: .object(["folder": .string(tree.rootURL.path), "bytes": .bytes(total), "items": .array(rows.map {
                    .object(["path": .string($0.path), "bytes": .bytes($0.bytes), "isFolder": .bool($0.isFolder), "notes": .array($0.notes.map(JSON.string))])
                })]),
                text: "\(tree.rootURL.path): \(total.formattedBytes)\n" + table(rows.map { ($0.bytes, $0.path + ($0.notes.isEmpty ? "" : "  (\($0.notes.joined(separator: ", ")))")) })
            )
        }
    }

    private var clean: Command {
        Command(name: "clean", summary: "What macontrol's catalog can clean: caches, logs, build data, old agent versions. Safe items may go to the Trash without asking; Review and Manual are for the user.", parameters: [
            Parameter(name: "safety", help: "Only safe, review or manual"),
            Parameter(name: "limit", kind: .int, help: "How many to list (default 40)"),
        ]) { arguments in
            let only = try arguments["safety"]?.string.map { name in
                guard let level = SafetyLevel(rawValue: name) else { throw AgentError.usage("safety is safe, review or manual.") }
                return level
            }
            let rules = service.rules
            let items = try await service.scanClean().filter { only == nil || $0.rule.safety == only }.map { service.item(for: $0, reason: nil, rules: rules) }
            let shown = items.prefix(max(1, arguments["limit"]?.int ?? 40))
            let free = items.filter(\.checked).reduce(0) { $0 + $1.bytes }
            return Output(
                json: .object([
                    "items": .array(shown.map { item in
                        .object([
                            "path": .string(item.path), "bytes": .bytes(item.bytes), "rule": .string(item.rule ?? ""), "safety": .string(item.safety.rawValue),
                            "agentMayMove": .bool(item.checked), "hold": item.hold.map(JSON.string) ?? .null, "effect": .string(item.card.effect),
                        ])
                    }),
                    "total": .int(items.count), "agentMayMoveBytes": .bytes(free),
                ]),
                text: table(shown.map { ($0.bytes, "\($0.safety.rawValue.padding(toLength: 7, withPad: " ", startingAt: 0)) \($0.rule ?? "")  \($0.path)\($0.hold.map { "  (\($0))" } ?? "")") })
                    + (items.count > shown.count ? "\n… and \(items.count - shown.count) more (--limit)" : "")
                    + "\n\(free.formattedBytes) can go without asking"
            )
        }
    }

    private var projects: Command {
        Command(name: "projects", summary: "Build output, dependencies and git worktrees left in project folders. Always needs the user's approval.", parameters: [
            Parameter(name: "folder", help: "Where your projects are", isPositional: true, isRequired: true),
        ]) { arguments in
            let found = ProjectLeftover.find(in: try await tree(arguments["folder"]?.string))
            return Output(
                json: .array(found.map { .object(["path": .string($0.path), "bytes": .bytes($0.bytes), "kind": .string($0.kind.rawValue), "effect": .string($0.kind.effect)]) }),
                text: found.isEmpty ? "Nothing found." : table(found.map { ($0.bytes, "\($0.kind.title)  \($0.path)") })
            )
        }
    }

    private var apps: Command {
        Command(name: "apps", summary: "Installed apps. To remove one, spotlight it: the user uninstalls it in the app.") { _ in
            let apps = try await uninstaller().installedApps().sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            return Output(json: .array(apps.map {
                .object(["name": .string($0.name), "path": .string($0.url.path), "id": $0.bundleIdentifier.map(JSON.string) ?? .null,
                         "version": $0.version.map(JSON.string) ?? .null, "kind": .string($0.kind.rawValue)])
            }), text: apps.map { "\($0.name)  \($0.version ?? "")  \($0.url.path)" }.joined(separator: "\n"))
        }
    }

    private var leftovers: Command {
        Command(name: "leftovers", summary: "What an app would leave behind, with the evidence for each item.", parameters: [
            Parameter(name: "app", help: "Its name, bundle id or path", isPositional: true, isRequired: true),
        ]) { arguments in
            let wanted = arguments["app"]?.string ?? ""
            let uninstaller = uninstaller()
            let matches = try await uninstaller.installedApps().filter {
                $0.name.caseInsensitiveCompare(wanted) == .orderedSame || $0.bundleIdentifier == wanted || $0.url.path == expand(wanted).path
            }
            guard let app = matches.first else { throw AgentError.usage("No installed app is called \"\(wanted)\". See mctl apps.") }
            let plan = try await uninstaller.plan(for: app)
            return Output(
                json: .object([
                    "app": .string(app.url.path), "bytes": .bytes(plan.appMeasurement.allocated), "blocker": plan.blocker.map(JSON.string) ?? .null,
                    "leftovers": .array(plan.leftovers.map {
                        .object(["path": .string($0.url.path), "bytes": .bytes($0.measurement.allocated), "evidence": .string($0.evidence.rawValue),
                                 "note": $0.note.map(JSON.string) ?? .null, "needsAdministrator": .bool($0.needsAdministrator)])
                    }),
                ]),
                text: table([(plan.appMeasurement.allocated, app.url.path)] + plan.leftovers.map { ($0.measurement.allocated, "\($0.url.path)  (\($0.evidence.rawValue)\($0.note.map { "; \($0)" } ?? ""))") })
                    + (plan.blocker.map { "\n\($0)" } ?? "")
            )
        }
    }

    private var grew: Command {
        Command(name: "grew", summary: "Folders that grew or shrank since an earlier look. The first run only takes the starting point.", parameters: [
            Parameter(name: "folder", help: "Folder to compare (default: your home)", isPositional: true),
            Parameter(name: "days", kind: .int, help: "Compare with the newest look at least this many days old (default: the previous look)"),
        ]) { arguments in
            let tree = try await tree(arguments["folder"]?.string)
            let new = GrowthStore.snapshot(of: tree)
            let earlier = growth.history(of: tree.rootURL)
            let cutoff = new.date.addingTimeInterval(-Double(arguments["days"]?.int ?? 0) * 86_400)
            let old = earlier.last { $0.date <= cutoff } ?? earlier.first
            try growth.add(new, of: tree.rootURL)
            guard let old else {
                return Output(json: .object(["since": .null, "changes": .array([])]), text: "This is the starting point: \(new.total.formattedBytes). Run it again later to see what grew.")
            }
            let changes = GrowthStore.changes(from: old, to: new)
            let since = old.date.formatted(.iso8601)
            return Output(
                json: .object(["since": .string(since), "before": .bytes(old.total), "after": .bytes(new.total), "changes": .array(changes.map {
                    .object(["path": .string($0.path), "before": .bytes($0.before), "after": .bytes($0.after), "delta": .int(Int($0.delta))])
                })]),
                text: "Since \(since): \(old.total.formattedBytes) then, \(new.total.formattedBytes) now\n"
                    + (changes.isEmpty ? "No folder changed by 50 MB or more." : changes.prefix(30).map { "\(signed($0.delta))  \($0.path)" }.joined(separator: "\n"))
            )
        }
    }

    // MARK: Planning

    private var plan: Command {
        Command(name: "plan", summary: "Make a plan: a list of items to move to the Trash, each with a reason. Nothing moves until apply, or until the user approves it on screen.", parameters: [
            Parameter(name: "items", kind: .items, help: "Paths, each with your reason for the user"),
            Parameter(name: "rules", kind: .list, help: "Catalog rules to include whole, as named by clean"),
            Parameter(name: "safe", kind: .flag, help: "Include everything that may go without asking"),
            Parameter(name: "title", help: "What this plan is for, shown to the user"),
            Self.agentName,
        ]) { arguments in
            var items = try await service.items(for: proposals(arguments))
            let ids = Set((arguments["rules"]?.array ?? []).compactMap(\.string))
            if let unknown = ids.first(where: { id in !service.cleaner.catalog.rules.contains { $0.id == id } }) {
                throw AgentError.usage("There is no rule \"\(unknown)\". See mctl clean.")
            }
            let wantsSafe = arguments["safe"]?.bool == true
            if wantsSafe || !ids.isEmpty {
                let rules = service.rules
                items += try await service.scanClean().map { service.item(for: $0, reason: nil, rules: rules) }.filter { item in
                    item.rule.map(ids.contains) == true || (wantsSafe && item.checked)
                }
            }
            guard !items.isEmpty else { throw AgentError.usage("The plan is empty. Give items, rules or safe.") }
            return output(try service.create(title: arguments["title"]?.string ?? "Free up space", agent: agent(arguments), items: items))
        }
    }

    private var add: Command {
        Command(name: "add", summary: "Add paths to a plan the user has not decided yet. They see it at once if it is on screen.", parameters: [
            Parameter(name: "session", help: "The plan's id", isPositional: true, isRequired: true),
            Parameter(name: "items", kind: .items, help: "Paths, each with your reason", isRequired: true),
        ]) { arguments in
            output(try service.add(try await service.items(for: proposals(arguments)), to: id(arguments)))
        }
    }

    private var freeUp: Command {
        Command(name: "ensure-free", summary: "Plan just enough to reach an amount of free space, Safe items first. Makes a plan; apply or show it next.", parameters: [
            Parameter(name: "size", help: "Such as 20GB", isPositional: true, isRequired: true),
            Self.agentName,
        ]) { arguments in
            let target = try Self.bytes(arguments["size"]?.string ?? "")
            let (items, missing) = try await service.planToFree(target)
            guard !items.isEmpty else {
                return Output(
                    json: .object(["session": .null, "missing": .bytes(missing)]),
                    text: missing == 0 ? "There is already \(target.formattedBytes) free." : "Nothing left to clean. Still \(missing.formattedBytes) short.", exitCode: missing == 0 ? 0 : 1
                )
            }
            let session = try service.create(title: "Reach \(target.formattedBytes) of free space", agent: agent(arguments), items: items)
            var result = output(session)
            if case .object(var object) = result.json {
                object["missing"] = .bytes(missing)
                result.json = .object(object)
            }
            if missing > 0 { result.text += "\nEven with all of it, \(missing.formattedBytes) short." }
            return result
        }
    }

    private var sessions: Command {
        Command(name: "sessions", summary: "Recent plans, newest first.") { _ in
            let all = service.store.all().prefix(20)
            return Output(json: .array(try all.map { try summary($0) }), text: all.isEmpty ? "No plans yet." : all.map {
                "\($0.id)  \($0.state.rawValue)  \($0.title)  (\($0.agent), \($0.items.count) items)"
            }.joined(separator: "\n"))
        }
    }

    private var session: Command {
        Command(name: "session", summary: "A plan as it is now: what the user ticked or unticked, and what happened to each item.", parameters: [
            Parameter(name: "session", help: "The plan's id", isPositional: true, isRequired: true),
        ]) { arguments in output(try service.store.load(id(arguments))) }
    }

    // MARK: Showing and deciding

    private var show: Command {
        Command(name: "show", summary: "Put a plan on the user's screen, in the macontrol app. Only when they ask to see it, or a decision is needed. Then call wait.", parameters: [
            Parameter(name: "session", help: "The plan's id", isPositional: true, isRequired: true),
            Parameter(name: "tui", kind: .flag, help: "In the terminal instead: gives the command for the user to run in a window of their own"),
            Parameter(name: "background", kind: .flag, help: "Open the app without bringing it to the front"),
        ]) { arguments in
            var session = try service.store.load(id(arguments))
            if session.isOpen, !session.items.isEmpty {
                session = try service.store.update(session.id) { $0.state = .waiting }
            }
            let command = "mctl tui \(session.id)"
            if arguments["tui"]?.bool == true {
                return Output(json: .object(["session": .string(session.id), "command": .string(command)]), text: "Ask the user to run this in their own terminal window: \(command)")
            }
            try await openApp(session, arguments["background"]?.bool == true)
            return Output(json: .object(["session": .string(session.id), "shown": .bool(true)]), text: "Shown in macontrol. mctl wait \(session.id) returns their decision.")
        }
    }

    private var spotlight: Command {
        Command(name: "spotlight", summary: "Point the user at one folder on the Disk Map, or at an app in Uninstall, with a short note.", parameters: [
            Parameter(name: "path", help: "The folder, file or app", isPositional: true, isRequired: true),
            Parameter(name: "note", help: "What to tell the user about it", isRequired: true),
            Parameter(name: "background", kind: .flag, help: "Open the app without bringing it to the front"),
            Self.agentName,
        ]) { arguments in
            let url = expand(arguments["path"]?.string ?? "")
            guard FileIdentity(url: url) != nil else { throw AgentError.usage("There is nothing at \(url.path).") }
            let session = try service.create(
                title: "Look at \(url.lastPathComponent)", agent: agent(arguments), items: [],
                spotlight: AgentSession.Spotlight(path: url.path, note: arguments["note"]?.string ?? "")
            )
            try await openApp(session, arguments["background"]?.bool == true)
            return Output(json: .object(["session": .string(session.id), "shown": .bool(true)]), text: "Shown in macontrol.")
        }
    }

    private var wait: Command {
        Command(name: "wait", summary: "Wait for the user's decision on a plan. The app moves what they approve; you get the result.", parameters: [
            Parameter(name: "session", help: "The plan's id", isPositional: true, isRequired: true),
            Parameter(name: "timeout", kind: .int, help: "Seconds to wait (default 600; use 50 or less from MCP and call again)"),
        ]) { arguments in
            let id = try id(arguments)
            let deadline = Date().addingTimeInterval(Double(min(max(arguments["timeout"]?.int ?? 600, 0), 86_400)))
            var session = try service.store.load(id)
            while !session.isDecided, Date() < deadline {
                try await Task.sleep(for: .seconds(1))
                session = try service.store.load(id)
            }
            var result = output(session)
            if !session.isDecided {
                result.text = "No decision yet.\n" + result.text
                result.exitCode = 2
            }
            return result
        }
    }

    private var apply: Command {
        Command(name: "apply", summary: "Move what you may move alone to the Trash: checked Safe items, and what the user's rules allow. The rest stays in the plan for the user: show it. Can be undone.", parameters: [
            Parameter(name: "session", help: "The plan's id", isPositional: true, isRequired: true),
        ], isReadOnly: false) { arguments in
            let session = try await service.apply(id(arguments), by: .agent)
            var result = output(session)
            if session.state == .waiting { result.text += "\nThe rest needs the user: mctl show \(session.id)" }
            return result
        }
    }

    private var ask: Command {
        Command(name: "ask", summary: "Ask the user on their phone through OpenCommunicate, and carry out the answer. Works only if their rules file names a recipient.", parameters: [
            Parameter(name: "session", help: "The plan's id", isPositional: true, isRequired: true),
            Parameter(name: "timeout", kind: .int, help: "Seconds to wait for the answer (default 900)"),
        ], isReadOnly: false) { arguments in
            let rules = service.rules
            guard rules.problems.isEmpty else { throw AgentError.rules(rules.problems) }
            guard let recipient = rules.phone else {
                throw AgentError.usage("The user has not set up phone questions. They can add an opencom line to \(service.rulesURL.path).")
            }
            var session = try service.store.load(id(arguments))
            guard session.isOpen else { throw AgentError.notOpen(session.state) }
            // Unticked items wait for a person's tick, which a yes-or-no question can't give: ask about all that may go.
            // They stay unticked on screen until the answer is yes.
            session = try service.store.update(session.id) { $0.state = .waiting }
            func tickAll(_ session: inout AgentSession) {
                for index in session.items.indices where !session.items[index].isBlocked && session.items[index].status == .pending { session.items[index].checked = true }
            }
            var question = session
            tickAll(&question)
            guard !question.chosen.isEmpty else { throw AgentError.usage("Nothing in this plan can be moved.") }
            switch try await phone.ask(about: question, phone: recipient, timeout: min(max(arguments["timeout"]?.int ?? 900, 10), 86_400)) {
            case .approved:
                let approved = try service.store.update(session.id, revision: session.revision) { tickAll(&$0) }
                return output(try await service.apply(session.id, by: .person(revision: approved.revision)))
            case .declined: return output(try service.decline(session.id, revision: session.revision))
            case .none:
                var result = output(session)
                result.text = "No answer yet.\n" + result.text
                result.exitCode = 2
                return result
            }
        }
    }

    private var undo: Command {
        Command(name: "undo", summary: "Put back what a plan moved to the Trash.", parameters: [
            Parameter(name: "session", help: "The plan's id", isPositional: true, isRequired: true),
        ], isReadOnly: false) { arguments in
            let session = try service.store.load(id(arguments))
            var restored: [String] = []
            var failed: [(String, String)] = []
            // The file says which batches; the journal says whether an agent made them. Only those are an agent's to undo.
            let own = Set(await service.trash.history().filter { $0.agent != nil }.map(\.batch))
            for batch in session.batches where own.contains(batch) {
                for outcome in await service.trash.undo(batch: batch) {
                    switch outcome {
                    case .restored(let url): restored.append(url.path)
                    case .failed(let url, let message): failed.append((url.path, message))
                    }
                }
            }
            return Output(
                json: .object(["restored": .array(restored.map(JSON.string)), "failed": .array(failed.map { .object(["path": .string($0.0), "reason": .string($0.1)]) })]),
                text: (["Put back \(restored.count)."] + failed.map { "Not put back: \($0.0) (\($0.1))" }).joined(separator: "\n"),
                exitCode: failed.isEmpty ? 0 : 1
            )
        }
    }

    private var history: Command {
        Command(name: "history", summary: "What macontrol removed, newest first, with the agent and reason where there was one.", parameters: [
            Parameter(name: "limit", kind: .int, help: "How many to list (default 30)"),
        ]) { arguments in
            let entries = await service.trash.history().prefix(max(1, arguments["limit"]?.int ?? 30))
            return Output(json: .array(try entries.map { try JSON(encoding: $0) }), text: entries.isEmpty ? "Nothing removed yet." : table(entries.map {
                ($0.allocated, "\($0.restored ? "put back" : $0.isPermanent ? "deleted" : "in Trash")  \($0.originalPath)\($0.agent.map { "  (\($0))" } ?? "")\($0.reason.map { ": \($0)" } ?? "")")
            }))
        }
    }

    private var rules: Command {
        Command(name: "rules", summary: "The user's rules for agents. Read them before planning; only the user changes them.") { _ in
            let rules = service.rules
            return Output(
                json: .object([
                    "file": .string(service.rulesURL.path), "never": .array(rules.never.map(JSON.string)), "ask": .array(rules.ask.map(JSON.string)),
                    "allow": .array(rules.allow.map(JSON.string)), "canAskOnPhone": .bool(rules.phone != nil), "problems": .array(rules.problems.map(JSON.string)),
                ]),
                text: ([service.rulesURL.path] + rules.problems.map { "Problem: \($0)" } + rules.never.map { "never \($0)" } + rules.ask.map { "ask \($0)" }
                    + rules.allow.map { "allow \($0)" } + (rules.phone == nil ? [] : ["phone questions are on"])
                    + (rules.never.isEmpty && rules.ask.isEmpty && rules.allow.isEmpty ? ["No rules: Safe items may go to the Trash without asking, the rest needs the user."] : [])).joined(separator: "\n")
            )
        }
    }

    // MARK: Helpers

    private func id(_ arguments: Command.Arguments) throws -> String {
        let id = arguments["session"]?.string ?? ""
        guard AgentSession.isValid(id: id) else { throw AgentError.noSuchSession(id) }
        return id
    }

    private func agent(_ arguments: Command.Arguments) -> String {
        let name = (arguments["agent"]?.string ?? "").printable.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? "An agent" : String(name.prefix(40))
    }

    private func proposals(_ arguments: Command.Arguments) -> [AgentService.Proposal] {
        (arguments["items"]?.array ?? []).compactMap { item in
            item["path"]?.string.map { AgentService.Proposal(url: expand($0), reason: item["reason"]?.string) }
        }
    }

    /// `standardized`, not `standardizedFileURL`: that one drops /private, and the catalog's own paths keep it.
    private func expand(_ path: String) -> URL { URL(fileURLWithPath: (path as NSString).expandingTildeInPath).standardized }

    private func tree(_ folder: String?) async throws -> ScanTree {
        let root = folder.map(expand) ?? FileManager.default.homeDirectoryForCurrentUser
        for try await event in service.engine.scan(root) {
            if case .completed(let tree) = event { return tree }
        }
        throw AgentError.usage("\(root.path) could not be scanned.")
    }

    private func summary(_ session: AgentSession) throws -> JSON {
        .object([
            "session": .string(session.id), "state": .string(session.state.rawValue), "title": .string(session.title), "agent": .string(session.agent),
            "items": .int(session.items.count), "checkedBytes": .bytes(session.chosenBytes), "inTrashBytes": .bytes(session.inTrashBytes),
            "updated": .string(session.updated.formatted(.iso8601)),
        ])
    }

    private func output(_ session: AgentSession) -> Command.Output {
        let items = session.items.map { item -> JSON in
            .object([
                "path": .string(item.path), "bytes": .bytes(item.bytes), "rule": item.rule.map(JSON.string) ?? .null, "safety": .string(item.safety.rawValue),
                "checked": .bool(item.checked), "status": .string(item.status.rawValue), "hold": item.hold.map(JSON.string) ?? .null,
                "blocked": .bool(item.isBlocked), "message": item.message.map(JSON.string) ?? .null, "reason": item.card.why.map(JSON.string) ?? .null,
            ])
        }
        var text = "\(session.id)  \(session.state.rawValue)  \(session.title)\n" + table(session.items.map { item in
            let mark = switch item.status {
            case .inTrash: "in Trash "
            case .notMoved: "not moved"
            case .pending: item.checked ? "[x]      " : "[ ]      "
            }
            return (item.bytes, "\(mark) \(item.path)\((item.message ?? item.hold).map { "  (\($0))" } ?? "")")
        })
        if session.chosenBytes > 0 { text += "\nChecked: \(session.chosenBytes.formattedBytes)" }
        if session.inTrashBytes > 0 { text += "\n\(session.inTrashBytes.formattedBytes) in the Trash. It comes back when the user empties the Trash; mctl undo \(session.id) puts it back." }
        return Command.Output(
            json: .object([
                "session": .string(session.id), "state": .string(session.state.rawValue), "title": .string(session.title), "items": .array(items),
                "checkedBytes": .bytes(session.chosenBytes), "inTrashBytes": .bytes(session.inTrashBytes),
            ]), text: text
        )
    }

    private func table(_ rows: [(bytes: UInt64, text: String)]) -> String {
        rows.map { row in
            let size = row.bytes.formattedBytes
            return String(repeating: " ", count: max(0, 10 - size.count)) + size + "  " + row.text.printable
        }.joined(separator: "\n")
    }

    private func signed(_ delta: Int64) -> String { (delta < 0 ? "-" : "+") + UInt64(delta.magnitude).formattedBytes }

    /// "20GB", "1.5 TB", "500 MB": decimal, as macOS counts.
    static func bytes(_ text: String) throws -> UInt64 {
        guard let match = text.uppercased().wholeMatch(of: /\s*(\d+(?:\.\d+)?)\s*(MB|GB|TB)\s*/), let number = Double(match.1), number < 1_000_000 else {
            throw AgentError.usage("\"\(text.printable)\" is not a size. Write it like 20GB.")
        }
        return UInt64(number * (match.2 == "MB" ? 1e6 : match.2 == "GB" ? 1e9 : 1e12))
    }

    /// The app this tool came with, else the installed one, if it knows `macontrol://` links.
    static func openInApp(_ session: AgentSession, inBackground: Bool) async throws {
        guard let app = Bundle.enclosingApp ?? NSWorkspace.shared.urlForApplication(toOpen: session.link) else {
            throw AgentError.usage("The macontrol app is not installed, or is too old to show plans. The user can run: mctl tui \(session.id)")
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = !inBackground
        configuration.addsToRecentItems = false
        _ = try await NSWorkspace.shared.open([session.link], withApplicationAt: app, configuration: configuration)
    }
}

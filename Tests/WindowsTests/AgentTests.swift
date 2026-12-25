@testable import AgentKit
@testable import Cleaner
import Foundation
import MacontrolCore
@testable import MacontrolUI
import Safety
import ScanEngine
import Testing
import WinSDK

@Suite struct AgentTests {
    @Test func everyCatalogRuleIsUsable() throws {
        let (catalog, rejections) = try CleanupCatalog.unvalidatedBundled().validated()
        #expect(catalog.rules.count > 20 && rejections.isEmpty, "\(rejections)")
    }

    @Test func aCleanFindsAndMovesCaches() async throws {
        let box = try Sandbox()
        try box.file("AppData/Local/npm-cache/_cacache/content/a", size: 60_000)
        try box.file("AppData/Local/Google/Chrome/User Data/Default/Cache/f_1", size: 70_000)
        try box.file("AppData/Local/Google/Chrome/User Data/Default/History", size: 80_000)
        try box.file("AppData/Local/Temp/new.tmp")
        let service = try box.service()
        var found = Set<String>()
        for try await item in service.cleaner.scan() { found.insert(String(item.url.path.dropFirst(box.home.path.count + 1))) }
        #expect(found.contains("AppData/Local/npm-cache/_cacache/content") && found.contains("AppData/Local/Google/Chrome/User Data/Default/Cache"), "\(found)")
        #expect(!found.contains { $0.contains("History") })
    }

    /// Hangs if the way up from the file that stays does not end at the drive. Without that way: an agent could name a file in
    /// a cache as the one that stays, and empty the cache next.
    @Test func aPlanNamesTheFileThatStays() async throws {
        let box = try Sandbox(), service = try box.service()
        let copy = try box.file("Pictures/a.bin"), kept = try box.file("Pictures/b.bin"), inCache = try box.file("AppData/Local/npm-cache/_cacache/content/a")
        #expect(try await service.items(for: [.init(url: copy, reason: nil, copyOf: kept)]).first?.copyOf == kept.path)
        await #expect(throws: AgentError.self) { try await service.items(for: [.init(url: copy, reason: nil, copyOf: inCache)]) }
    }

    @Test func rulesUnderstandDriveLetters() throws {
        let home = URL(fileURLWithPath: "C:/Users/me")
        // Notepad ends lines with both characters.
        let rules = AgentRules(text: "never C:\\Users\\me\\Work\r\nask ~\\Downloads\r\n", catalog: try .bundled(), home: home)
        #expect(rules.problems.isEmpty, "\(rules.problems)")
        #expect(rules.verdict(path: "c:/users/ME/work/x", rule: "npm-cache", safety: .safe) == .never("Your rules say never: \(rules.never[0])"))
        #expect(rules.verdict(path: "C:/Users/me/Downloads/x", rule: "npm-cache", safety: .safe) == .person("Your rules say ask: \(rules.ask[0])"))
        #expect(rules.verdict(path: "C:/Users/me/Workshop", rule: "npm-cache", safety: .safe) == .agent)
    }

    @Test func plansSurviveManyWriters() async throws {
        let box = try Sandbox(), store = try box.service().store
        let session = AgentSession(title: "Plan", agent: "Tester")
        try store.save(session)
        try await withThrowingTaskGroup { group in
            for _ in 0..<20 { group.addTask { try store.update(session.id) { $0.title += "x" } } }
            try await group.waitForAll()
        }
        #expect(try store.load(session.id).title == "Plan" + String(repeating: "x", count: 20))
    }

    /// A virus scanner opens a new file for a moment, and Windows then refuses to read or replace it: a plan was lost
    /// for the agent, or a tick was not saved.
    @Test func aPlanSomeoneElseHasOpenIsStillReadAndSaved() throws {
        let box = try Sandbox(), store = try box.service().store
        let session = AgentSession(title: "Plan", agent: "Tester")
        try store.save(session)
        let path = store.folder.appendingPathComponent(session.id + ".json").path.windowsPath
        for work in [{ _ = try store.load(session.id) }, { try store.save(session) }] as [() throws -> Void] {
            // Read, shared with nobody.
            let handle = path.withCString(encodedAs: UTF16.self) { CreateFileW($0, 0x8000_0000, 0, nil, 3, 0x80, nil) }
            #expect(handle != INVALID_HANDLE_VALUE)
            // Let go by a thread of its own: a task can wait seconds for its turn while other tests run, and no program
            // that looks at a new file holds it that long.
            nonisolated(unsafe) let held = handle
            Thread.detachNewThread {
                Sleep(200)
                CloseHandle(held)
            }
            try work()
        }
    }

    @MainActor @Test func everyScreenDraws() async throws {
        let box = try Sandbox()
        try box.file("AppData/Local/npm-cache/_cacache/content/a", size: 60_000)
        try box.file("Videos/film.mp4", size: 900_000)
        try box.file("Projects/app/node_modules/x/index.js", size: 90_000)
        let ui = TerminalUI(model: .terminal(service: try box.service()))
        await ui.model.diskMap.scan(box.home)
        #expect(SidebarItem.allCases.count == 8)
        for (index, screen) in SidebarItem.allCases.enumerated() {
            ui.press(.character(Character(String(index + 1))))
            #expect(ui.model.selection == screen)
            // The smallest first: a window too small to show anything takes no key but `q`.
            for size in [(30, 8), (120, 36), (72, 18)] {
                ui.tick()
                _ = ui.render(columns: size.0, rows: size.1)
                await ui.layOutMap()
                let canvas = ui.render(columns: size.0, rows: size.1)
                #expect(!canvas.changes(from: nil, trueColor: true).isEmpty)
            }
        }
        ui.press(.character("2"))
        for _ in 0..<3 {
            ui.press(.character("v"))
            _ = ui.render(columns: 120, rows: 36)
            await ui.layOutMap()
            #expect(ui.render(columns: 120, rows: 36).changes(from: nil, trueColor: true).contains("Videos"))
        }
    }
}

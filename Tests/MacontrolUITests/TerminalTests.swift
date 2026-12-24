import AgentKit
import Cleaner
import Foundation
@testable import MacontrolUI
import Testing

/// The terminal screens are drawn into a grid, so these read what a user would see. No terminal is opened.
@Suite struct TerminalTests {
    func press(_ ui: TerminalUI, _ keys: String) { for key in keys { ui.press(.character(key)) } }

    /// Set MCTL_FRAMES to a folder to keep the frames as text.
    @discardableResult
    func frame(_ ui: TerminalUI, _ columns: Int = 120, _ rows: Int = 36, name: String? = nil) -> String {
        let canvas = ui.render(columns: columns, rows: rows)
        if let name, let folder = ProcessInfo.processInfo.environment["MCTL_FRAMES"] {
            try? Data(canvas.text.utf8).write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".txt"))
            try? Data(canvas.changes(from: nil, trueColor: true).utf8).write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".ans"))
        }
        return canvas.text
    }

    @Test(arguments: SidebarItem.allCases)
    func everyScreenDrawsAtEverySize(item: SidebarItem) async {
        let ui = TerminalUI(model: .demo(selection: item))
        for (columns, rows) in [(72, 18), (80, 24), (120, 36), (220, 60), (20, 5), (1, 1)] {
            frame(ui, columns, rows)
            await ui.layOutMap()
            let text = frame(ui, columns, rows, name: "\(item.rawValue)-\(columns)")
            if columns >= 72 { for other in SidebarItem.allCases { #expect(text.contains(other.title)) } }
        }
    }

    @Test func numbersSwitchScreensAsInTheApp() {
        let ui = TerminalUI(model: .demo())
        for (index, item) in SidebarItem.allCases.enumerated() {
            press(ui, "\(index + 1)")
            #expect(ui.model.selection == item)
        }
    }

    @Test func spaceTicksTheLineUnderTheCursor() {
        let ui = TerminalUI(model: .demo(selection: .clean))
        frame(ui)
        let item = ui.model.clean.groups[0].items.first { $0.canClean }!
        while ui.cursorRow?.id != item.url.path { ui.press(.down); frame(ui) }
        let before = ui.model.clean.isChecked(item)
        press(ui, " ")
        #expect(ui.model.clean.isChecked(item) != before)
    }

    /// Fails if Return confirms, or if the question can be skipped.
    @Test func movingAlwaysAsksAndReturnIsNotYes() {
        let ui = TerminalUI(model: .demo(selection: .clean))
        frame(ui)
        press(ui, "m")
        #expect(frame(ui, name: "clean-confirm").contains("to the Trash?"))
        ui.press(.enter)
        #expect(ui.model.clean.review != nil && ui.model.clean.review?.isWorking == false)
        ui.press(.escape)
        #expect(ui.model.clean.review == nil)
    }

    /// No key turns hardcore mode on.
    @Test func hardcoreModeHasNoKey() {
        for item in SidebarItem.allCases {
            let ui = TerminalUI(model: .demo(selection: item))
            for value in UInt8(32)..<127 { frame(ui); press(ui, String(UnicodeScalar(value))) }
            #expect(!ui.model.hardcore.isOn && !ui.model.hardcore.isAsking)
        }
    }

    /// Fails if pasted bytes reach `press`: a clipboard could say "m", then "y".
    @Test func pastesPressNothing() {
        var reader = TerminalKeyReader()
        #expect(reader.keys(from: Array("\u{1B}[200~my".utf8)).isEmpty)
        #expect(reader.keys(from: Array("y\r\u{1B}[201~q".utf8)) == [.character("q")])
        #expect(reader.keys(from: Array("\u{1B}[A\u{1B}OB\u{1B}é\u{3}".utf8)) == [.up, .down, .escape, .character("é"), .control("c")])
    }

    @Test func theAgentScreenShowsReasonsAndForecast() {
        let ui = TerminalUI(model: .demo(selection: .agent))
        let text = frame(ui, 140, 50, name: "agent")
        for words in ["Prepared by Claude Code", "Why", "You last opened Sketchbook in June.", "Without it", "To undo", "Now", "After", "Google Chrome is running"] {
            #expect(text.contains(words), "\(words)")
        }
        // Blocked: Space does nothing.
        ui.press(.end)
        frame(ui, 140, 50)
        press(ui, " ")
        #expect(ui.model.agent.current?.items.last?.checked == false)
    }

    @Test func enterOpensAFolderAndLeftGoesBackUp() async {
        let ui = TerminalUI(model: .demo(selection: .diskMap))
        frame(ui)
        await ui.layOutMap()
        frame(ui, name: "map")
        let top = ui.model.diskMap.focus
        ui.press(.enter)
        #expect(ui.model.diskMap.focus != top)
        frame(ui)
        ui.press(.left)
        #expect(ui.model.diskMap.focus == top)
    }

    @Test func aSpotlightShowsItsNote() async throws {
        let ui = TerminalUI(model: .demo(selection: .diskMap))
        let node = try #require(ui.model.diskMap.tree?.sortedChildren(of: 0).first)
        let url = try #require(ui.model.diskMap.url(of: node))
        #expect(ui.model.diskMap.putSpotlight(on: url, note: "Look here"))
        frame(ui)
        await ui.layOutMap()
        #expect(frame(ui, name: "spotlight").contains("Look here"))
        #expect(ui.cursorRow?.id == String(node))
        ui.press(.escape)
        #expect(ui.model.diskMap.spotlight == nil)
    }

    @Test func textFits() {
        #expect(TerminalCanvas.fit("abcdefgh", to: 5) == "abcd…" && TerminalCanvas.fit("abcdefgh", to: 5, middle: true) == "ab…gh")
        #expect(TerminalCanvas.width(of: "日本e\u{301}🙂") == 7)
        #expect(TerminalCanvas.wrap("one two  three", to: 7) == ["one two", "three"] && TerminalCanvas.wrap("abcdefghij", to: 4) == ["abcd", "efgh", "ij"])
        var canvas = TerminalCanvas(columns: 4, rows: 1)
        canvas.put("日本語", x: 0, y: 0)
        #expect(canvas.text.contains("日"))
        #expect(canvas.changes(from: canvas, trueColor: true).isEmpty)
        #expect(TerminalColor.rgb(255, 0, 0).code(background: false, trueColor: false) == "38;5;196")
    }
}

@Suite struct AgentScreenTests {
    @Test func theForecastNeverPromisesMoreThanTheDisk() throws {
        var session = AgentModel.demo().sessions[0]
        let forecast = try #require(SpaceForecast(session))
        #expect(forecast.planned == session.chosenBytes && forecast.freeAfter == forecast.freeBefore + session.chosenBytes)
        session.capacity = 32_000_000_000
        #expect(SpaceForecast(session)?.freeAfter == 32_000_000_000)
        session.availableBefore = nil
        #expect(SpaceForecast(session) == nil)
    }

    @Test func blockedItemsCannotBeTicked() throws {
        let model = AgentModel.demo()
        let blocked = try #require(model.current?.items.first { $0.isBlocked })
        model.setChecked(true, blocked)
        #expect(model.current?.items.first { $0.path == blocked.path }?.checked == false)
    }

    /// Any page can open a link, so it only ever shows a plan that exists.
    @Test func linksOnlyShowKnownPlans() {
        let model = AppModel.demo()
        model.open(URL(string: "macontrol://session/00000000")!)
        #expect(model.selection == .overview)
        model.open(AgentModel.demo().sessions[0].link)
        #expect(model.selection == .agent)
    }

    @Test func aMovedItemLeavesTheMap() throws {
        let map = DiskMapModel.demo()
        let node = try #require(map.tree?.sortedChildren(of: 0).first)
        let url = try #require(map.url(of: node)), before = try #require(map.tree?.allocatedSize(of: 0))
        map.takeOff([url])
        #expect(map.tree?.isRemoved(node) == true && map.inTrashBytes > 0 && (map.tree?.allocatedSize(of: 0) ?? 0) < before)
    }
}

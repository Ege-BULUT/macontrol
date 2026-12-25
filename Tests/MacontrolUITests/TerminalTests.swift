import AgentKit
import Cleaner
import Foundation
@testable import MacontrolUI
import os
import Safety
import ScanEngine
import Testing
import TestSupport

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
        // Its figures come with the first reading.
        await ui.model.memory.refresh()
        for (columns, rows) in [(72, 18), (80, 24), (120, 36), (220, 60), (20, 5), (1, 1)] {
            frame(ui, columns, rows)
            await ui.layOutMap()
            let text = frame(ui, columns, rows, name: "\(item.rawValue)-\(columns)")
            if columns >= 72 { for other in SidebarItem.allCases { #expect(text.contains(other.title)) } }
        }
    }

    @Test func numbersSwitchScreensAsInTheApp() {
        let ui = TerminalUI(model: .demo())
        for item in SidebarItem.allCases {
            press(ui, String(item.digit))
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

    /// The only way to an update in the terminal: a question with a `y`, and Return is not it.
    @Test func anUpdateIsInstalledOnlyAfterYes() async throws {
        let ui = TerminalUI(model: .demo(updates: .demo()))
        #expect(frame(ui, name: "overview-update").contains("New: 0.5.0"))
        press(ui, "U")
        #expect(frame(ui, name: "update-question").contains("Update to macontrol 0.5.0?"))
        ui.press(.enter)
        frame(ui)
        try await Task.sleep(for: .milliseconds(20))
        #expect(!ui.model.updates.isInstalled)
        press(ui, "s")
        #expect(!ui.model.updates.isOn && frame(ui).contains("Look at every start"))
        press(ui, "y")
        for _ in 0..<100 where !ui.model.updates.isInstalled { try await Task.sleep(for: .milliseconds(10)) }
        #expect(ui.model.updates.isInstalled)
    }

    /// `mctl tui` on a Mac: the app looks for updates there, so nothing here offers one.
    @Test func withoutUpdatesThereIsNoKeyForThem() {
        let ui = TerminalUI(model: .demo())
        frame(ui)
        press(ui, "U")
        #expect(!ui.showsUpdates && !frame(ui).contains("Updates"))
        press(ui, "?")
        #expect(!frame(ui, 160, 60).contains("new version"))
    }

    /// Fails if Return confirms, or if the question can be skipped.
    @Test func movingAlwaysAsksAndReturnIsNotYes() async {
        let ui = TerminalUI(model: .demo(selection: .clean))
        frame(ui)
        press(ui, "m")
        #expect(frame(ui, name: "clean-confirm").contains("to the Trash?"))
        ui.press(.enter)
        // A yes starts a task: give it time to be seen.
        try? await Task.sleep(for: .milliseconds(100))
        #expect(ui.model.clean.review?.isWorking == false && ui.model.clean.review?.report == nil)
        ui.press(.escape)
        #expect(ui.model.clean.review == nil)
    }

    /// Fails if a copy or an app goes without a question, or if Return is a yes.
    @Test(arguments: [(SidebarItem.duplicates, "Move 3 copies to the Trash?"), (.memory, "Quit Browser?")])
    func removingCopiesAndQuittingAskFirst(item: SidebarItem, question: String) async {
        let ui = TerminalUI(model: .demo(selection: item))
        await ui.model.memory.refresh()
        frame(ui)
        if item == .memory { press(ui, " ") }
        press(ui, "m")
        #expect(frame(ui, name: "\(item.rawValue)-confirm").contains(question))
        ui.press(.enter)
        try? await Task.sleep(for: .milliseconds(100))
        #expect((ui.model.duplicates.review?.isWorking ?? ui.model.memory.review?.isWorking) == false)
        #expect(ui.model.duplicates.review?.report == nil && ui.model.memory.review?.stillOpen == nil)
        ui.press(.escape)
        #expect(ui.model.duplicates.review == nil && ui.model.memory.review == nil)
    }

    /// `backend` moves the copies: three files of the same bytes in a temporary home.
    private func duplicates(in tmp: TemporaryDirectory, _ backend: @escaping @Sendable (URL) throws -> URL) throws -> TerminalUI {
        for name in ["a", "b", "c"] { try tmp.file("home/\(name).bin", size: 1_200_000) }
        let home = tmp.url.appendingPathComponent("home"), demo = AppModel.demo()
        let trash = TrashService(journalURL: tmp.url.appendingPathComponent("records/journal.jsonl"), backend: TrashBackend(moveToTrash: backend), home: home)
        let model = DuplicatesModel(engine: ScanEngine(), trash: trash)
        model.scan(.folder(home))
        return TerminalUI(model: AppModel(
            selection: .duplicates, fullDiskAccess: .granted, volume: nil, diskMap: demo.diskMap, clean: demo.clean, uninstall: demo.uninstall, history: demo.history, duplicates: model
        ))
    }

    /// Without it: many big files are compared one after the other, and nothing ends it but quitting.
    /// The limit counts the wait for the main actor too, which all of these tests share: a minute was not enough.
    @Test(.timeLimit(.minutes(15))) func stopLeavesTheRestWhereItIs() async throws {
        let tmp = try TemporaryDirectory(), trash = try tmp.directory("Trash")
        let hasStarted = OSAllocatedUnfairLock(initialState: false), goOn = DispatchSemaphore(value: 0)
        let ui = try duplicates(in: tmp) { url in
            hasStarted.withLock { $0 = true }
            goOn.wait()
            let place = trash.appendingPathComponent(url.lastPathComponent)
            try FileManager.default.moveItem(at: url, to: place)
            return place
        }
        let model = ui.model.duplicates
        await model.finishScan()
        press(ui, "am")
        // Not before it runs: x is no key then.
        press(ui, "x")
        #expect(!frame(ui).contains("Stop"))
        let work = Task { await model.confirmReview() }
        while !hasStarted.withLock({ $0 }) { try await Task.sleep(for: .milliseconds(5)) }
        #expect(frame(ui).contains("Stop"))
        press(ui, "x")
        goOn.signal()
        goOn.signal()
        await work.value
        #expect(model.review?.report?.outcomes.map(\.isTrashed) == [true, false])
        #expect(model.groups.map(\.files.count) == [2])
        #expect(!frame(ui).contains("Stop  "))
    }

    /// Without the switch: ⌘R on a list of copies reads the whole disk and leaves the list as it is.
    @Test func scanAgainMeansWhatTheScreenShows() async throws {
        let tmp = try TemporaryDirectory(), ui = try duplicates(in: tmp) { $0 }, model = ui.model
        await model.duplicates.finishScan()
        #expect(model.duplicates.groups.count == 1)
        model.rescan()
        #expect(model.duplicates.isScanning && !model.isScanning)
        // While it runs, neither key starts over.
        press(ui, "rh")
        #expect(model.duplicates.scope != .home)
        await model.duplicates.finishScan()
        try tmp.file("other/a.bin", size: 10)
        model.choose(tmp.url.appendingPathComponent("other"))
        await model.duplicates.finishScan()
        #expect(model.duplicates.groups.isEmpty && model.duplicates.hasScanned && !model.isScanning)
        model.selection = .memory
        model.rescan()
        #expect(!model.isScanning)
        #expect(await until { model.memory.reading != nil })
        // A folder for the Disk Map, chosen where nothing of its scan shows.
        model.choose(tmp.url.appendingPathComponent("other"))
        #expect(model.isScanning && model.selection == .diskMap)
        model.stopScan()
    }

    /// Without it: only the home folder can be compared, and on Windows there is no window with "Choose Folder…".
    @Test func anotherFolderCanBeTyped() async throws {
        let tmp = try TemporaryDirectory(), ui = try duplicates(in: tmp) { $0 }, model = ui.model.duplicates
        await model.finishScan()
        for name in ["d", "e"] { try tmp.file("rq/\(name).bin", size: 1_300_000) }
        press(ui, "f" + tmp.url.path + "/rqq")
        #expect(frame(ui).contains("/rqq▏") && !ui.isDone)
        ui.press(.enter)
        #expect(frame(ui).contains("There is no such folder.") && !model.isScanning)
        ui.press(.backspace)
        #expect(!frame(ui).contains("There is no such folder."))
        ui.press(.enter)
        #expect(model.isScanning && !ui.isFiltering)
        await model.finishScan()
        #expect(model.groups.map { $0.files.map(\.url.lastPathComponent).sorted() } == [["d.bin", "e.bin"]])
        // A file is no folder. What is dropped on a terminal is written for a shell.
        press(ui, "f")
        ui.press(.paste("'\(tmp.url.path)/rq/d.bin'"))
        ui.press(.enter)
        #expect(ui.folder.hasSuffix("/rq/d.bin") && frame(ui).contains("There is no such folder."))
        #expect(TerminalUI.unquoted("/My\\ Files\\ \\(1\\) ") == "/My Files (1)")
        ui.press(.escape)
        // Escape leaves everything as it was.
        press(ui, "f/")
        ui.press(.escape)
        #expect(!ui.isFiltering && !model.isScanning && model.groups.count == 1)
    }

    /// Without the prompt: the path that follows "f" is read as keys once the scan is over. "a" ticks all, "m" asks, "y" answers.
    @Test func aPathTypedWhileItScansIsNoAnswer() async throws {
        let tmp = try TemporaryDirectory(), ui = try duplicates(in: tmp) { $0 }, model = ui.model.duplicates
        #expect(model.isScanning)
        press(ui, "f~/Fa")
        #expect(frame(ui).contains("Folder: ~/Fa▏"))
        await model.finishScan()
        frame(ui)
        press(ui, "mily")
        #expect(ui.folder == "~/Family" && model.selection.isEmpty && model.review == nil)
        // A button beside the prompt would type its letter.
        let empty = TerminalUI(model: ui.model)
        ui.model.duplicates.scan(.folder(try tmp.directory("nothing")))
        await model.finishScan()
        frame(empty)
        #expect(empty.targets.contains { $0.id == "message-f" })
        press(empty, "f")
        frame(empty)
        #expect(!empty.targets.contains { $0.id.hasPrefix("message-") })
    }

    /// Without it: an arrow while the path is typed ends the prompt, and the rest of the path ticks all, asks and answers.
    @Test(arguments: [TerminalKey.up, .down]) func anArrowLeavesTheTypedFolderOpen(arrow: TerminalKey) async throws {
        let tmp = try TemporaryDirectory(), ui = try duplicates(in: tmp) { _ in throw CocoaError(.fileWriteNoPermission) }, model = ui.model.duplicates
        await model.finishScan()
        frame(ui)
        press(ui, "f/F")
        ui.press(arrow)
        for key in "amily" { frame(ui); press(ui, String(key)) }
        await Task {}.value
        #expect(ui.folder == "/Family" && model.selection.isEmpty && model.review == nil)
    }

    /// Without the look at what was drawn: keys typed ahead, or into a window that shows nothing, tick, ask and answer.
    @Test func onlyAQuestionThatShowsIsAnswered() async throws {
        let tmp = try TemporaryDirectory(), ui = try duplicates(in: tmp) { _ in throw CocoaError(.fileWriteNoPermission) }, model = ui.model.duplicates
        await model.finishScan()
        frame(ui, 40, 12)
        press(ui, "am")
        #expect(model.selection.isEmpty && model.review == nil)
        frame(ui)
        press(ui, "amy")
        await Task {}.value
        #expect(model.review?.isWorking == false && model.review?.report == nil)
        frame(ui)
        frame(ui, 71, 18)
        press(ui, "y")
        await Task {}.value
        #expect(model.review?.isWorking == false && model.review?.report == nil)
        frame(ui)
        press(ui, "y")
        #expect(await until { model.review?.report != nil })
        frame(ui, 40, 12)
        press(ui, "q")
        #expect(ui.isDone)
    }

    /// Without the wait: the second half of a double click on "Move to Trash" stops the work, or closes its result unread.
    @Test(arguments: [(80, 24), (120, 36)]) func aDoubleClickOnTheAnswerIsOneAnswer(columns: Int, rows: Int) async throws {
        let tmp = try TemporaryDirectory(), trash = try tmp.directory("Trash"), goOn = DispatchSemaphore(value: 0)
        let ui = try duplicates(in: tmp) { url in
            goOn.wait()
            let place = trash.appendingPathComponent(url.lastPathComponent)
            try FileManager.default.moveItem(at: url, to: place)
            return place
        }
        let model = ui.model.duplicates
        await model.finishScan()
        press(ui, "am")
        frame(ui, columns, rows)
        try await Task.sleep(for: .milliseconds(420))
        let box = try #require(ui.targets.last { $0.id == "confirm" }?.area)
        ui.press(mouse(.click, box.x + 16, box.y + 1))
        #expect(await until { model.review?.isWorking == true })
        frame(ui, columns, rows)
        let stop = try #require(ui.targets.last { $0.id == "stop" }?.area)
        #expect(stop.contains(box.x + 16, box.y + 1))
        ui.press(mouse(.click, box.x + 16, box.y + 1))
        #expect(model.review?.isStopped == false)
        goOn.signal()
        goOn.signal()
        #expect(await until { model.review?.report != nil })
        frame(ui, columns, rows)
        try click(ui, "close")
        #expect(model.review?.report?.outcomes.map(\.isTrashed) == [true, true])
        try await Task.sleep(for: .milliseconds(420))
        try click(ui, "close")
        #expect(model.review == nil)
    }

    /// Without it: Esc, another choice, m and y arrive together, as over a slow connection, and y answers a question that was
    /// never drawn, because the one before it had the same words.
    @Test func aNewQuestionWithTheSameWordsIsNotAnswered() async throws {
        let ui = TerminalUI(model: .demo(selection: .duplicates)), model = ui.model.duplicates
        press(ui, "m")
        frame(ui)
        ui.press(.escape)
        model.keepOnly(model.groups[0].files[2], in: model.groups[0])
        press(ui, "my")
        try await Task.sleep(for: .milliseconds(20))
        #expect(model.review?.report == nil && model.review?.isWorking == false)
        frame(ui)
        press(ui, "y")
        #expect(await until { model.review?.report != nil })
    }

    /// Without it: every screen asks the kernel about every process, every three seconds.
    @Test func onlyMemoryReadsTheMemory() async throws {
        let ui = TerminalUI(model: .demo(selection: .overview))
        ui.tick()
        // Whatever the tick started has run up to its first wait once this has.
        await Task {}.value
        #expect(!ui.model.memory.isRefreshing && ui.model.memory.reading == nil)
        ui.show(.memory)
        ui.tick()
        #expect(await until { ui.model.memory.reading != nil })
    }

    /// Without a button that is there from the start: a double click on the box that agrees to a removal from iCloud also confirms
    /// it, or closes the question, because "Move to Trash" appears right under the pointer.
    @Test(arguments: [(80, 24), (120, 36)]) func aDoubleClickOnTheCloudBoxIsNoAnswer(columns: Int, rows: Int) async throws {
        for offset in 0..<8 {
            let ui = TerminalUI(model: .demo(selection: .duplicates)), model = ui.model.duplicates, cloud = model.groups[0].files[1].url
            model.support.isInCloud = { $0 == cloud }
            press(ui, "m")
            _ = ui.render(columns: columns, rows: rows)
            try await Task.sleep(for: .milliseconds(420))
            let box = try #require(ui.targets.last { $0.id == "option" }?.area)
            for _ in 0..<2 {
                ui.press(.mouse(TerminalMouse(action: .click, x: box.x + offset, y: box.y)))
                _ = ui.render(columns: columns, rows: rows)
            }
            try await Task.sleep(for: .milliseconds(20))
            press(ui, "y")
            #expect(model.review != nil && model.review?.isWorking == false && model.review?.report == nil, "column \(offset)")
        }
    }

    private func until(_ isTrue: () -> Bool) async -> Bool {
        for _ in 0..<200 where !isTrue() { try? await Task.sleep(for: .milliseconds(5)) }
        return isTrue()
    }

    /// Fails if Return or a click on a line switches something: off also stops what runs.
    @Test func onlySpaceAndTheButtonSwitchAStartupItem() async throws {
        let ui = TerminalUI(model: .demo(selection: .startup)), before = ui.model.startup.items
        frame(ui)
        ui.press(.enter)
        let row = try #require(ui.cursorRow?.id)
        for action in [TerminalMouse.Action.click, .click, .secondClick] { try click(ui, "row-startup-\(row)", action); frame(ui) }
        // The row has no box to tick, so its left edge is nothing special.
        let area = try #require(ui.targets.last { $0.id == "row-startup-\(row)" }?.area)
        for x in area.x..<(area.x + 4) { ui.press(.mouse(TerminalMouse(action: .click, x: x, y: area.y))); frame(ui) }
        try await Task.sleep(for: .milliseconds(50))
        #expect(ui.model.startup.items == before)
        press(ui, " ")
        try await Task.sleep(for: .milliseconds(50))
        #expect(ui.model.startup.items != before)
    }

    /// No key turns hardcore mode on.
    @Test func hardcoreModeHasNoKey() {
        for item in SidebarItem.allCases {
            let ui = TerminalUI(model: .demo(selection: item))
            for value in UInt8(32)..<127 { frame(ui); press(ui, String(UnicodeScalar(value))) }
            #expect(!ui.model.hardcore.isOn && !ui.model.hardcore.isAsking)
        }
    }

    /// Fails if pasted bytes reach `press` as keys: a clipboard could say "m", then "y".
    @Test func pastesPressNothing() {
        var reader = TerminalKeyReader()
        #expect(reader.keys(from: Array("\u{1B}[200~m".utf8) + [0xC3]).isEmpty)
        #expect(reader.keys(from: [0xA9] + Array("y\r\u{1B}[201~q".utf8)) == [.paste("méy"), .character("q")])
        let ui = TerminalUI(model: .demo(selection: .clean)), before = ui.model.clean.selection
        frame(ui)
        ui.press(.paste("amyq"))
        #expect(ui.model.clean.review == nil && ui.model.clean.selection == before && !ui.isDone)
        press(ui, "/")
        ui.press(.paste("amy"))
        #expect(ui.model.clean.query == "amy")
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

    /// Fails if a mouse report that arrives in two halves is read as keys: "m" moves things to the Trash.
    @Test func mouseReports() {
        var reader = TerminalKeyReader()
        #expect(reader.keys(from: Array("\u{1B}[<0;10;5M\u{1B}[<0;10;5m\u{1B}[<2;1;1M".utf8)) == [mouse(.click, 9, 4), mouse(.move, 9, 4), mouse(.secondClick, 0, 0)])
        #expect(reader.keys(from: Array("\u{1B}[<64;3;4M\u{1B}[<65;3;4M\u{1B}[<35;3;4M".utf8)) == [mouse(.wheelUp, 2, 3), mouse(.wheelDown, 2, 3), mouse(.move, 2, 3)])
        let report = Array("\u{1B}[<0;10;5m".utf8)
        for cut in 1..<report.count {
            #expect(reader.keys(from: Array(report[..<cut])).isEmpty && reader.isWaiting, "\(cut)")
            #expect(reader.keys(from: Array(report[cut...])) == [mouse(.move, 9, 4)], "\(cut)")
        }
        #expect(reader.keys(from: [0x1B]).isEmpty && reader.isWaiting)
        #expect(reader.flush() == [.escape] && !reader.isWaiting)
        #expect(reader.keys(from: Array("\u{1B}[<0;0;5M\u{1B}[<0;5M\u{1B}[<9999999999999999999;1;1M".utf8)).isEmpty)
    }

    private func mouse(_ action: TerminalMouse.Action, _ x: Int, _ y: Int) -> TerminalKey { .mouse(TerminalMouse(action: action, x: x, y: y)) }

    /// The middle of something that can be clicked.
    private func click(_ ui: TerminalUI, _ id: String, _ action: TerminalMouse.Action = .click) throws {
        let area = try #require(ui.targets.last { $0.id == id }?.area, "\(id)")
        ui.press(mouse(action, area.x + area.width / 2, area.y + area.height / 2))
    }

    /// Every way in and out with the mouse, in every view.
    @Test(arguments: MapStyle.allCases)
    func theMouseGoesInAndOut(style: MapStyle) async throws {
        let ui = TerminalUI(model: .demo(selection: .diskMap)), map = ui.model.diskMap
        frame(ui)
        try click(ui, "style-\(style.rawValue)")
        #expect(map.style == style)
        frame(ui)
        await ui.layOutMap()
        frame(ui)
        let layout = try #require(map.layout), area = try #require(ui.targets.first { $0.id == "map" }?.area), top = map.focus
        #expect(layout.key.style == style)
        // The first cell of the largest folder that nothing lies on.
        let largest = try #require(layout.elements[layout.topLevel].first { $0.node.map { map.tree!.isExpandable($0) } ?? false }?.node)
        let cell = try #require((0..<area.width * area.height).lazy.map { (x: area.x + $0 % area.width, y: area.y + $0 / area.width) }.first { cell in
            layout.element(at: CGPoint(x: Double(cell.x - area.x) * 8 + 4, y: Double(cell.y - area.y) * 16 + 8)).map { layout.elements[$0].node == largest } ?? false
                && ui.targets.last { $0.area.contains(cell.x, cell.y) }?.id == "map"
        })
        let isPiled = map.pile.contains(largest)
        ui.press(mouse(.secondClick, cell.x, cell.y))
        #expect(map.pile.contains(largest) != isPiled)
        ui.press(mouse(.click, cell.x, cell.y))
        #expect(map.focus == largest)
        frame(ui)
        await ui.layOutMap()
        frame(ui)
        ui.press(mouse(.wheelDown, area.x + 2, area.y + 2))
        #expect(map.focus == top)
        // The rest of the same turn of the wheel.
        frame(ui)
        await ui.layOutMap()
        frame(ui)
        ui.press(mouse(.wheelUp, cell.x, cell.y))
        #expect(map.focus == top)
        try await Task.sleep(for: .milliseconds(300))
        ui.press(mouse(.wheelUp, cell.x, cell.y))
        #expect(map.focus == largest)
        frame(ui)
        try click(ui, "folder-\(top)")
        #expect(map.focus == top)
    }

    /// Fails if a folder appears without a flight, if the flight never ends, or if a still screen keeps sending.
    @Test func foldersFlyAndThenTheScreenIsStill() async throws {
        let ui = TerminalUI(model: .demo(selection: .diskMap), reducesMotion: false), map = ui.model.diskMap
        map.style = .cosmos
        frame(ui)
        await ui.layOutMap()
        frame(ui)
        #expect(!ui.isMoving)
        ui.press(.enter)
        frame(ui)
        await ui.layOutMap()
        #expect(ui.isMoving)
        let first = ui.render(columns: 120, rows: 36)
        try await Task.sleep(for: .milliseconds(200))
        let second = ui.render(columns: 120, rows: 36)
        #expect(!second.changes(from: first, trueColor: true).isEmpty)
        let start = MapClock.now
        while ui.isMoving, MapClock.now - start < 5 { try await Task.sleep(for: .milliseconds(20)) }
        #expect(!ui.isMoving)
        let still = ui.render(columns: 120, rows: 36)
        #expect(ui.render(columns: 120, rows: 36).changes(from: still, trueColor: true).isEmpty)
    }

    /// Fails if a click beside the question answers it, or if the second half of a double click can confirm.
    @Test func aClickConfirmsOnlyOnItsButtonAndNotAtOnce() async throws {
        let ui = TerminalUI(model: .demo(selection: .clean))
        frame(ui)
        press(ui, "m")
        frame(ui)
        ui.press(mouse(.click, 0, 0))
        try click(ui, "confirm")
        let review = try #require(ui.model.clean.review)
        #expect(!review.isWorking && review.report == nil)
        try click(ui, "close")
        #expect(ui.model.clean.review == nil)
    }

    @Test func textFits() {
        #expect(TerminalCanvas.fit("abcdefgh", to: 5) == "abcd…" && TerminalCanvas.fit("abcdefgh", to: 5, middle: true) == "ab…gh")
        #expect(TerminalCanvas.width(of: "日本e\u{301}🙂") == 7)
        #expect(TerminalCanvas.wrap("one two  three", to: 7) == ["one two", "three"] && TerminalCanvas.wrap("abcdefghij", to: 4) == ["abcd", "efgh", "ij"])
        var canvas = TerminalCanvas(columns: 4, rows: 1)
        canvas.put("日本語", x: 0, y: 0)
        #expect(canvas.text.contains("日"))
        #expect(canvas.changes(from: canvas, trueColor: true).isEmpty)
        #expect(Orbit.code(0xFF0000, isBackground: false, trueColor: false) == "38;5;196" && Orbit.code(0x123456, isBackground: true, trueColor: true) == "48;2;18;52;86")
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

    /// Without it: Duplicates names a file by its real path, and a map of a linked folder goes on showing what is gone.
    @Test func aMovedItemLeavesTheMapOfALinkedFolder() async throws {
        let tmp = try TemporaryDirectory(), file = try tmp.file("real/sub/a.bin", size: 100_000)
        try tmp.symlink("link", to: tmp.url.appendingPathComponent("real").path)
        let map = DiskMapModel(engine: ScanEngine(), trash: nil)
        await map.scan(tmp.url.appendingPathComponent("link"))
        let before = try #require(map.tree?.allocatedSize(of: 0))
        try FileManager.default.removeItem(at: file)
        map.takeOff([file])
        #expect(before > 0 && map.tree?.allocatedSize(of: 0) == 0)
    }

    @Test func aMovedItemLeavesTheMap() throws {
        let map = DiskMapModel.demo()
        let node = try #require(map.tree?.sortedChildren(of: 0).first)
        let url = try #require(map.url(of: node)), before = try #require(map.tree?.allocatedSize(of: 0))
        map.takeOff([url])
        #expect(map.tree?.isRemoved(node) == true && map.inTrashBytes > 0 && (map.tree?.allocatedSize(of: 0) ?? 0) < before)
    }
}

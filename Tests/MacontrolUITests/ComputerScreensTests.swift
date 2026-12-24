import Cleaner
import Foundation
import MacontrolCore
@testable import MacontrolUI
import Safety
import ScanEngine
import Testing
import TestSupport

@Suite struct DuplicatesModelTests {
    /// Without `canCheck`: ticking every box of a group takes the last copy.
    @Test func oneOfEveryGroupCannotBeTicked() {
        let model = DuplicatesModel.demo()
        for group in model.groups { for file in group.files { model.setChecked(true, file, in: group) } }
        for group in model.groups { #expect(group.files.count { !model.isChecked($0) } == 1) }
        let group = model.groups[0], last = group.files.first { !model.isChecked($0) }!
        #expect(!model.canCheck(last, in: group))
        model.toggle(last.url)
        #expect(!model.isChecked(last))
    }

    @Test func allCopiesAreEverythingButTheSuggestedOnes() {
        let model = DuplicatesModel.demo()
        model.chooseAll(true)
        #expect(model.hasAllChosen && model.selection.count == model.extraCount)
        #expect(model.groups.allSatisfy { !model.isChecked($0.files[0]) })
        model.chooseAll(false)
        #expect(model.selection.isEmpty)
        model.beginReview()
        #expect(model.review == nil)
    }

    /// Without it: "Select All Copies" undoes the choice of which file to keep, and the one the user wants goes.
    @Test func allCopiesKeepsWhatTheUserChoseToKeep() {
        let model = DuplicatesModel.demo(), group = model.groups[0]
        model.keepOnly(group.files[2], in: group)
        model.chooseAll(true)
        #expect(model.hasAllChosen && !model.isChecked(group.files[2]) && model.isChecked(group.files[0]))
        #expect(model.groups.dropFirst().allSatisfy { !model.isChecked($0.files[0]) })
    }

    /// Without the box: files in the cloud can be ticked, and Safety refuses every one of them.
    @Test func filesInTheCloudNeedABoxOfTheirOwn() async throws {
        let model = DuplicatesModel.demo(), cloud = model.groups[0].files[1].url
        model.support.isInCloud = { $0 == cloud }
        model.chooseAll(false)
        model.toggle(cloud)
        model.beginReview()
        #expect(model.review?.cloudCount == 1 && model.review?.canConfirm == false)
        await model.confirmReview()
        #expect(model.review?.report == nil)
        model.review?.cloudConfirmed = true
        await model.confirmReview()
        #expect(model.review?.report != nil)
        model.review = nil
        model.chooseAll(false)
        model.toggle(model.groups[1].files[1].url)
        model.beginReview()
        #expect(model.review?.canConfirm == true)
    }

    /// Without both sentences: the note on shared space takes the place of the warning that nothing can be put back.
    @Test func theHardcoreWarningStaysWithSharedSpace() {
        let shared = ReclaimEstimate(freesNow: 1, sharedElsewhere: 5)
        #expect(DuplicatesModel.footnote(.freesNow(shared), isHardcore: true, hasSelection: true).contains("can't be put back"))
        #expect(DuplicatesModel.footnote(.freesNow(shared), isHardcore: true, hasSelection: true).contains("is shared"))
        #expect(!DuplicatesModel.footnote(.freesNow(shared), isHardcore: false, hasSelection: true).contains("can't be put back"))
    }

    /// Without the order: a set has none, so the space bar on a whole group leaves any of its files.
    @Test func theSpaceBarOnAGroupLeavesTheSuggestedFile() {
        let model = DuplicatesModel.demo(), group = model.groups[0], urls = Set(group.files.map(\.url))
        model.chooseAll(false)
        for _ in 0..<20 {
            model.toggle(urls)
            #expect(model.chosen == Array(group.files.dropFirst()))
            model.toggle(urls)
            #expect(model.selection.isEmpty)
        }
        // Ticks the rest first.
        model.toggle(group.files[1].url)
        model.toggle(Set(group.files.dropFirst().map(\.url)))
        #expect(model.chosen == Array(group.files.dropFirst()))
    }

    @Test func everyFileNamesTheCopyThatStays() {
        let model = DuplicatesModel.demo()
        model.chooseAll(true)
        model.keepOnly(model.groups[0].files[2], in: model.groups[0])
        model.beginReview()
        let staying = Set(model.groups.flatMap(\.files).filter { !model.isChecked($0) }.map(\.url))
        #expect(model.review?.items.count == model.extraCount)
        #expect(model.review?.items.allSatisfy { $0.requiresCopy.map(staying.contains) == true } == true)
        #expect(model.review?.items.first?.requiresCopy == model.groups[0].files[2].url)
    }

    /// From files on disk to one that is left, and the group leaves the list.
    @Test func findsAndRemovesCopies() async throws {
        let tmp = try TemporaryDirectory(), trash = try tmp.directory("Trash")
        for path in ["home/a.bin", "home/b.bin", "home/other/c.bin"] { try tmp.file(path, size: 1_200_000) }
        try Data(repeating: 7, count: 1_200_000).write(to: tmp.file("home/unique.bin"))
        let service = TrashService(journalURL: tmp.url.appendingPathComponent("records/journal.jsonl"), backend: TrashBackend { url in
            let place = trash.appendingPathComponent(url.lastPathComponent)
            try FileManager.default.moveItem(at: url, to: place)
            return place
        }, home: tmp.url.appendingPathComponent("home"))
        let model = DuplicatesModel(engine: ScanEngine(), trash: service)
        var moved: [URL] = []
        model.onMoved = { moved = $0 }

        model.scan(.folder(tmp.url.appendingPathComponent("home")))
        #expect(model.isScanning)
        await model.finishScan()
        #expect(model.groups.map(\.files.count) == [3] && model.scanError == nil && !model.isScanning)

        model.chooseAll(true)
        model.beginReview()
        await model.confirmReview()

        #expect(model.review?.report?.outcomes.allSatisfy(\.isTrashed) == true)
        #expect(model.groups.isEmpty && model.selection.isEmpty && moved.count == 2)
        #expect(["a.bin", "b.bin", "other/c.bin"].count { FileManager.default.fileExists(atPath: tmp.url.path + "/home/" + $0) } == 1)
    }

    /// Without it: "No copies in …", though nobody looked, or though a file could not be read.
    @Test func saysNoCopiesOnlyWhenEveryFileWasCompared() async throws {
        let tmp = try TemporaryDirectory()
        try tmp.file("home/a.bin", size: 1_200_000)
        let model = DuplicatesModel(engine: ScanEngine(), trash: nil), home = ScanScope.folder(tmp.url.appendingPathComponent("home"))
        model.scan(home)
        await model.finishScan()
        #expect(model.hasScanned && model.unread == 0)
        model.scan()
        model.stop()
        await model.finishScan()
        #expect(!model.hasScanned && !model.headline.hasPrefix("No copies"))
        chmod(try tmp.file("home/b.bin", size: 1_200_000).path, 0)
        model.scan()
        await model.finishScan()
        #expect(model.groups.isEmpty && model.subheadline.hasPrefix("1 file could not be read."))
    }

    @Test func aFolderThatIsNotThereSaysSo() async {
        let model = DuplicatesModel(engine: ScanEngine(), trash: nil)
        model.scan(.folder(URL(fileURLWithPath: "/nowhere/at/all")))
        await model.finishScan()
        #expect(!model.isScanning && !model.hasScanned && model.subheadline.hasPrefix("The scan stopped"))
    }
}

@Suite struct MemoryModelTests {
    /// Processes that run, and the ones that were asked to quit.
    nonisolated final class Machine: @unchecked Sendable {
        var running: Set<Int32> = [1, 2, 3, 9], asked: [Int32] = [], refuses: Set<Int32> = [], closable: Set<Int32> = [1, 2, 9]
        var big: [Int32] = [1, 3], small: [Int32] = [2]
    }

    func model(_ machine: Machine) -> MemoryModel {
        MemoryModel(source: MemorySource(
            reading: { MemoryReading(total: 100, programs: 10 * UInt64(machine.running.count), system: 10, compressed: 0, swap: 0, pressure: .normal) },
            programs: {
                [ProgramMemory(id: "/A/Big.app", bytes: 900_000_000, processes: machine.big), ProgramMemory(id: "/A/Small.app", bytes: 5, processes: machine.small),
                 ProgramMemory(id: "/bin/tool", bytes: 60_000_000, processes: [4]), ProgramMemory(id: "/bin/tiny", bytes: 5, processes: [5])]
            },
            closable: { machine.closable },
            quit: { id in
                machine.asked.append(id)
                if !machine.refuses.contains(id) { machine.running.remove(id) }
            },
            isRunning: { machine.running.contains($0) }, patience: .milliseconds(10)
        ))
    }

    @Test func listsAppsAndWhatIsBig() async {
        let model = model(Machine())
        await model.refresh()
        #expect(model.rows.map(\.program.name) == ["Big", "Small", "tool"])
        #expect(model.rows.map(\.canQuit) == [true, true, false])
        model.setChecked(true, model.rows[2])
        #expect(model.chosen.isEmpty, "a program that can't be asked is never chosen")
    }

    /// Only the app itself is asked, not its helper, and one that stays open is named.
    @Test func asksTheChosenOnesAndSaysWhichStayOpen() async {
        let machine = Machine(), model = model(machine)
        machine.refuses = [2]
        await model.refresh()
        for row in model.rows { model.setChecked(true, row) }
        model.beginReview()
        #expect(machine.asked.isEmpty, "nothing is asked before the answer")
        await model.confirmReview()
        #expect(machine.asked == [1, 2])
        #expect(model.review?.stillOpen == ["/A/Small.app"] && model.review?.title == "1 of 2 apps quit")
        #expect(model.review?.before == 50 && model.review?.after == 60)
    }

    /// Without the second look: the app ended while the question was open, and another one got its process number.
    @Test func aProcessThatIsNoLongerOnTheListIsNotAsked() async {
        let machine = Machine(), model = model(machine)
        await model.refresh()
        model.setChecked(true, model.rows[0])
        model.beginReview()
        (machine.big, machine.small) = ([3], [1, 2])
        await model.confirmReview()
        #expect(machine.asked.isEmpty)
    }

    /// The same, and the number belongs to nobody who can be asked.
    @Test func aProcessThatEndedIsNotAsked() async {
        let machine = Machine(), model = model(machine)
        await model.refresh()
        model.toggle(["/A/Big.app", "/bin/tool"])
        #expect(model.chosen.map(\.id) == ["/A/Big.app"])
        model.beginReview()
        machine.closable = [2]
        await model.confirmReview()
        #expect(machine.asked.isEmpty)
    }

    /// Without it: a ticked app that ended on its own is ticked again when the person opens it anew.
    @Test func anAppThatEndedIsNoLongerTicked() async {
        let machine = Machine(), model = model(machine)
        await model.refresh()
        model.toggle(["/A/Big.app"])
        machine.closable = [2]
        await model.refresh()
        machine.closable = [1, 2]
        await model.refresh()
        #expect(model.rows[0].canQuit && model.chosen.isEmpty)
    }

    /// Without the short form: the kernel says nothing about a process of root, such as the `login` between Terminal and its
    /// shell, so the terminal that macontrol runs in was offered.
    @Test func findsTheParentOfAProcessThatBelongsToRoot() {
        let (own, starter) = (getpid(), getppid())
        #expect(MemorySource.parent(of: 1) == 0 && MemorySource.parent(of: own) == starter)
        #expect(MemorySource.parent(of: 99_999_999) == nil)
        #expect(MemorySource.ancestors(of: own).isSuperset(of: [own, starter]))
    }

    /// Without it: the list sorts itself again, the app under the cursor ends, and the cursor jumps to the top.
    @Test func theCursorKeepsItsPlaceWhenItsAppEnds() async {
        let machine = Machine(), demo = AppModel.demo()
        let ui = TerminalUI(model: AppModel(selection: .memory, fullDiskAccess: .granted, volume: nil, diskMap: demo.diskMap, clean: demo.clean, uninstall: demo.uninstall, history: demo.history, memory: model(machine)))
        await ui.model.memory.refresh()
        _ = ui.render(columns: 120, rows: 36)
        ui.press(.down)
        _ = ui.render(columns: 120, rows: 36)
        #expect(ui.cursorRow?.id == "/A/Small.app")
        machine.closable = [1]
        await ui.model.memory.refresh()
        _ = ui.render(columns: 120, rows: 36)
        #expect(ui.cursorRow?.id == "/bin/tool")
    }
}

@Suite struct StartupModelTests {
    nonisolated final class Machine: @unchecked Sendable {
        var isOn = true, obeys = true
    }

    func model(_ machine: Machine) -> StartupModel {
        let item = StartupItem(id: "a", name: "A", label: "a", program: nil, when: "", isOn: true, control: .user)
        return StartupModel(system: StartupSwitch(items: {
            var item = item
            item.isOn = machine.isOn
            return [item, StartupItem(id: "b", name: "B", label: "b", program: nil, when: "", isOn: true, control: .administrator)]
        }, set: { if machine.obeys { machine.isOn = $1 } }))
    }

    @Test func switchesBothWays() async {
        let machine = Machine(), model = model(machine)
        await model.reload()
        await model.set(model.items[0], false)
        #expect(!machine.isOn && !model.items[0].isOn && model.problems.isEmpty && model.headline == "1 program starts on its own")
        await model.set(model.items[0], true)
        #expect(machine.isOn && model.items[0].isOn)
    }

    /// Without asking the system again: the switch would show what the user wanted, not what is.
    @Test func saysWhenTheSystemDidNotSwitch() async {
        let machine = Machine(), model = model(machine)
        machine.obeys = false
        await model.reload()
        await model.set(model.items[0], false)
        #expect(model.items[0].isOn && model.problems["a"] == "macOS did not switch it.")
        await model.reload()
        #expect(model.problems.isEmpty, "what it says now is what is")
    }

    /// Without one target for all: the space bar on two items, one on and one off, swaps them.
    @Test func theSpaceBarOnSeveralTurnsThemAllOffFirst() async {
        let items = [("a", true), ("b", false)].map { StartupItem(id: $0.0, name: $0.0, label: $0.0, program: nil, when: "", isOn: $0.1, control: .user) }
        let model = StartupModel(system: nil, items: items)
        await model.toggle(["a", "b"])
        #expect(model.items.allSatisfy { !$0.isOn })
        await model.toggle(["a", "b"])
        #expect(model.items.allSatisfy { $0.isOn })
    }

    @Test func anAdministratorsItemIsNotTried() async {
        let model = model(Machine())
        await model.reload()
        await model.set(model.items[1], false)
        #expect(model.items[1].isOn && model.problems.isEmpty)
    }
}

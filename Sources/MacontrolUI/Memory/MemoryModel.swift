import Cleaner
import Foundation
import MacontrolCore
import Observation

/// Where the figures come from and what asks an app to quit. The real one is per system; tests and the demo have their own.
struct MemorySource {
    var reading: @Sendable () -> MemoryReading?
    var programs: @Sendable () -> [ProgramMemory]
    /// Processes that can be asked to quit, as the user would: apps with a window or a menu bar icon, not the system's own,
    /// and not this one.
    var closable: () -> Set<Int32>
    /// Asks as ⌘Q does, so an app with unsaved work can ask first. Nothing here ends a program by force.
    var quit: (Int32) -> Void
    var isRunning: (Int32) -> Bool
    /// How long an app gets before the screen says that it is still open.
    var patience = Duration.seconds(10)
}

struct MemoryRow: Identifiable, Hashable {
    var program: ProgramMemory
    /// Its processes that can be asked to quit.
    var closable: [Int32]
    var id: String { program.id }
    var canQuit: Bool { !closable.isEmpty }
}

/// The open question, and then what came of it.
struct MemoryReview: Identifiable {
    let id = UUID()
    let rows: [MemoryRow]
    var isWorking = false
    /// Set when done: the ones that are still open.
    var stillOpen: Set<String>?
    /// The ones that were asked. An app can stop being one that macontrol may ask while the question is open.
    var asked: Set<String> = []
    var before: UInt64?
    var after: UInt64?
}

@Observable
public final class MemoryModel {
    private(set) var reading: MemoryReading?
    private(set) var rows: [MemoryRow] = []
    private(set) var selection: Set<String> = []
    var review: MemoryReview?

    private let source: MemorySource
    private(set) var isRefreshing = false

    init(source: MemorySource) { self.source = source }

    /// Programs smaller than this are many and hold little; an app that can be quit is always listed.
    private static let smallest: UInt64 = 50_000_000

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        let (ask, list) = (source.reading, source.programs)
        // Asks the kernel about every process.
        let (reading, programs) = await Task.detached { (ask(), list()) }.value
        let closable = source.closable()
        self.reading = reading
        rows = programs.map { MemoryRow(program: $0, closable: $0.processes.filter(closable.contains)) }.filter { $0.canQuit || $0.program.bytes >= Self.smallest }
        selection.formIntersection(rows.filter(\.canQuit).map(\.id))
    }

    /// While the screen is shown.
    func follow() async {
        while !Task.isCancelled {
            await refresh()
            try? await Task.sleep(for: .seconds(3))
        }
    }

    func isChecked(_ row: MemoryRow) -> Bool { selection.contains(row.id) }

    func setChecked(_ checked: Bool, _ row: MemoryRow) {
        if checked && row.canQuit { selection.insert(row.id) } else { selection.remove(row.id) }
    }

    /// The space bar: ticks them all, or unticks them when they all are.
    func toggle(_ ids: Set<String>) {
        let rows = rows.filter { $0.canQuit && ids.contains($0.id) }, all = rows.allSatisfy(isChecked)
        for row in rows { setChecked(!all, row) }
    }

    var chosen: [MemoryRow] { rows.filter(isChecked) }
    var chosenBytes: UInt64 { chosen.reduce(0) { $0 + $1.program.bytes } }

    func beginReview() {
        guard review == nil, !chosen.isEmpty else { return }
        review = MemoryReview(rows: chosen)
    }

    func confirmReview() async {
        guard let pending = review, !pending.isWorking, pending.stillOpen == nil else { return }
        review?.isWorking = true
        review?.before = source.reading()?.available
        // The app may have ended while the question was open, and another program may have its number now.
        let list = source.programs, now = Dictionary(await Task.detached { list() }.value.map { ($0.id, $0.processes) }, uniquingKeysWith: +)
        // By app, what is still there, and of that what may be asked.
        let there = Dictionary(uniqueKeysWithValues: pending.rows.map { row in (row.id, row.closable.filter { now[row.id]?.contains($0) == true }) })
        let asked = there.mapValues { processes in processes.filter { source.closable().contains($0) } }.filter { !$0.value.isEmpty }
        for row in pending.rows { asked[row.id]?.forEach(source.quit) }
        let clock = ContinuousClock(), deadline = clock.now + source.patience
        while asked.values.joined().contains(where: source.isRunning), clock.now < deadline { try? await Task.sleep(for: .milliseconds(250)) }
        // An app that updated itself meanwhile runs under another path: it was not asked, and it did not quit.
        let open = Set(pending.rows.filter { $0.closable.contains(where: source.isRunning) }.map(\.id))
        selection.subtract(pending.rows.map(\.id).filter { !open.contains($0) })
        // One that began before the apps quit knows only the old figures.
        while isRefreshing { try? await Task.sleep(for: .milliseconds(20)) }
        await refresh()
        guard review?.id == pending.id else { return }
        review?.isWorking = false
        review?.stillOpen = open
        review?.asked = Set(asked.keys)
        review?.after = reading?.available
    }
}

/// What the Memory screen says, in the window and in the terminal.
extension MemoryModel {
    var headline: String {
        guard let reading else { return "Memory" }
        return "\(reading.available.formattedBytes) available of \(reading.total.formattedBytes)"
    }

    var subheadline: String {
        guard let reading else { return "" }
        let swap = reading.swap >= 1_000_000_000 ? " \(reading.swap.formattedBytes) is moved out to the disk." : ""
        return switch reading.pressure {
        case .normal: "\(Here.system) has the memory it needs, so quitting apps won't make this \(Here.computer) faster now.\(swap)"
        case .tight: "This \(Here.computer) is getting short of memory. Quitting a big app helps.\(swap)"
        case .critical: "This \(Here.computer) is out of memory. Quit a big app now.\(swap)"
        }
    }

    /// Without the empty ones. `place` is the same for the same part, whatever is left out.
    var parts: [(name: String, bytes: UInt64, place: Int)] {
        guard let reading else { return [] }
        // Windows says neither how much it squeezed together nor what it uses itself.
        return [(reading.system == 0 ? "In use" : "Programs", reading.programs), ("Compressed", reading.compressed), (Here.system, reading.system), ("Available", reading.available)]
            .enumerated().map { ($1.0, $1.1, $0) }.filter { $0.1 > 0 }
    }

    var selectionSummary: String {
        chosen.isEmpty ? "Nothing selected" : "\(chosen.count == 1 ? "1 app" : "\(chosen.count) apps") selected, holding \(chosenBytes.formattedBytes)"
    }

    static let footnote = "macontrol asks an app to quit, as its own menu does. An app with unsaved work asks you first."
    #if os(Windows)
    static let noQuit = "Runs in the background or as an administrator, or holds a terminal, so macontrol does not ask it to quit."
    #else
    static let noQuit = "Runs in the background, belongs to macOS, or holds this terminal, so macontrol does not ask it to quit."
    #endif
    static let cannotQuit = "macontrol can't quit these"
    /// At the end of the list.
    static let aboutTheList = "Only your own programs are listed. A size includes what \(Here.system) compressed or moved out to the disk, so together they can be more than this \(Here.computer) has."
}

extension MemoryReview {
    var title: String {
        let count = rows.count == 1 ? "1 app" : "\(rows.count) apps"
        guard let stillOpen else { return "Quit \(rows.count == 1 ? rows[0].program.name : count)?" }
        let quit = rows.count - stillOpen.count
        return quit == rows.count ? "\(rows.count == 1 ? rows[0].program.name : count) quit" : quit == 0 ? "Still open" : "\(quit) of \(count) quit"
    }

    var message: String {
        guard let stillOpen else { return MemoryModel.footnote }
        let open = (stillOpen.isDisjoint(with: asked) ? "" : "An app that is still open may be waiting for your answer. ")
            + (stillOpen.isSubset(of: asked) ? "" : "macontrol could not ask every one of them: an app without a window or a menu bar icon can't be asked. ")
        guard let before, let after, after > before else { return open + "Available memory did not grow." }
        return open + "\((after - before).formattedBytes) more memory is available."
    }
}

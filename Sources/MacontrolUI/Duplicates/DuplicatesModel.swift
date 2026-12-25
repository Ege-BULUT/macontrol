import Foundation
import MacontrolCore
import Observation
import Safety
import ScanEngine

/// The open question: exactly the files that go, each with the copy that stays, fixed when it opens.
struct DuplicateReview: Identifiable, RemovalConfirmation {
    let id = UUID()
    let items: [TrashItem]
    var isWorking = false
    var report: TrashReport?
    var run = RemovalRun()
    /// How many of them are in the cloud, and whether the user agreed that those go from every device.
    var cloudCount = 0
    var cloudConfirmed = false
    /// Stop was pressed, perhaps before there was anything to stop: the restore point takes a while.
    var isStopped = false
    var canConfirm: Bool { cloudCount == 0 || cloudConfirmed }
}

/// Files that hold the same bytes, and which of them go. One of every group always stays: this model never ticks the last
/// one, and Safety compares each file with the one that stays right before it moves.
@Observable
public final class DuplicatesModel {
    private(set) var groups: [DuplicateGroup]
    private(set) var selection: Set<URL> = []
    private(set) var scope = ScanScope.home
    private(set) var isScanning = false
    private(set) var hasScanned: Bool
    private(set) var progress: DuplicateProgress?
    /// What could not be read, so nobody knows whether it has copies.
    private(set) var unreadNote: String?
    private(set) var scanError: String?
    private(set) var estimate = SpaceEstimate.working
    var review: DuplicateReview?
    /// The app's one switch; `AppModel` hands every screen the same instance.
    var hardcore = HardcoreMode()
    var support = RemovalSupport()
    /// Files that left their place, for the Disk Map.
    var onMoved: ([URL]) -> Void = { _ in }

    private let engine: ScanEngine?
    private let trash: TrashService?
    private var scanTask: Task<Void, Never>?
    private var removal: Task<TrashReport, Never>?

    /// No engine and no Trash: sample groups, and nothing real is read or moved.
    public init(engine: ScanEngine?, trash: TrashService?, groups: [DuplicateGroup] = []) {
        self.engine = engine
        self.trash = trash
        self.groups = groups
        hasScanned = !groups.isEmpty
    }

    // MARK: Scanning

    /// Reads files, so it starts only when asked to.
    func scan(_ scope: ScanScope? = nil) {
        guard let engine, review == nil else { return }
        if let scope { self.scope = scope }
        scanTask?.cancel()
        (isScanning, scanError, progress, unreadNote) = (true, nil, nil, nil)
        (groups, selection, estimate, hasScanned) = ([], [], .working, false)
        let folder = self.scope.url
        scanTask = Task {
            do {
                let found = try await engine.duplicates(in: folder) { news in
                    Task { @MainActor in if self.isScanning { self.progress = news } }
                }
                guard !Task.isCancelled else { return }
                (groups, unreadNote, hasScanned) = (found.groups, found.unreadNote, true)
            } catch {
                guard !Task.isCancelled else { return }
                scanError = error.localizedDescription
            }
            isScanning = false
        }
    }

    func stop() {
        scanTask?.cancel()
        isScanning = false
    }

    /// For tests: waits for the scan that runs.
    func finishScan() async { await scanTask?.value }

    // MARK: Choosing

    func isChecked(_ file: DuplicateFile) -> Bool { selection.contains(file.url) }

    /// False for the last file of its group that stays.
    func canCheck(_ file: DuplicateFile, in group: DuplicateGroup) -> Bool {
        isChecked(file) || group.files.contains { $0.url != file.url && !isChecked($0) }
    }

    func setChecked(_ checked: Bool, _ file: DuplicateFile, in group: DuplicateGroup) {
        if !checked { selection.remove(file.url) } else if canCheck(file, in: group) { selection.insert(file.url) }
    }

    func toggle(_ url: URL) {
        guard let group = groups.first(where: { $0.files.contains { $0.url == url } }), let file = group.files.first(where: { $0.url == url }) else { return }
        setChecked(!isChecked(file), file, in: group)
    }

    /// The space bar on several files: ticks them all, or unticks them when they all are. Goes through the suggested files
    /// last, so they are the ones that stay when a whole group is meant.
    func toggle(_ urls: Set<URL>) {
        let ticked = selection.intersection(urls)
        for group in groups {
            for file in group.files.dropFirst() + group.files.prefix(1) where urls.contains(file.url) { setChecked(true, file, in: group) }
        }
        // Nothing more could be ticked.
        if selection.intersection(urls) == ticked { selection.subtract(ticked) }
    }

    /// Ticks every file of the group but `file`.
    func keepOnly(_ file: DuplicateFile, in group: DuplicateGroup) {
        selection.formUnion(group.files.map(\.url))
        selection.remove(file.url)
    }

    /// Everything but one file of each group, or nothing. The one that stays is the first that the user left unticked, which
    /// is the suggested one where nothing was ticked yet.
    func chooseAll(_ all: Bool) {
        guard all else { return selection = [] }
        for group in groups { keepOnly(group.files.first { !isChecked($0) } ?? group.files[0], in: group) }
    }

    var hasAllChosen: Bool { selection.count == extraCount }
    var extraCount: Int { groups.reduce(0) { $0 + $1.files.count - 1 } }
    /// An upper bound: see `DuplicateGroup.extra`.
    var extraBytes: UInt64 { groups.reduce(0) { $0 + $1.extra } }
    var chosen: [DuplicateFile] { groups.flatMap(\.files).filter(isChecked) }

    // MARK: What it frees

    struct EstimateKey: Hashable {
        let selection: Set<URL>
        let mode: DeletionMode
    }

    /// Drives `.task(id:)`: the selection, and the mode, because some files go to the Trash even in hardcore mode. Nil while
    /// the result shows, which compares what became free with the estimate the user agreed to.
    var estimateKey: EstimateKey? { isScanning || review?.report != nil ? nil : EstimateKey(selection: selection, mode: review?.run.mode ?? hardcore.mode) }

    /// Asks the engine, which knows that clones share their bytes. Called from `.task(id: estimateKey)`.
    func refreshEstimate() async {
        guard let key = estimateKey else { return }
        let counted = key.mode == .permanent ? chosen.filter { support.trashOnlyReason($0.url) == nil } : chosen
        let allocated = counted.reduce(0) { $0 + $1.allocated }
        guard let engine else {
            estimate = .freesNow(ReclaimEstimate(freesNow: allocated, sharedElsewhere: 0))
            return
        }
        estimate = .working
        try? await Task.sleep(for: .milliseconds(200))
        guard !Task.isCancelled else { return }
        let result = try? await engine.reclaimable(counted.map(\.url))
        guard !Task.isCancelled else { return }
        estimate = result.map(SpaceEstimate.freesNow) ?? .atMost(allocated)
    }

    // MARK: Review and removal

    func beginReview() {
        guard !selection.isEmpty, review == nil, !isScanning else { return }
        let items = groups.flatMap { group in
            // Never nil: `setChecked` leaves one.
            group.files.first { !isChecked($0) }.map { stays in
                group.files.filter(isChecked).map { TrashItem(url: $0.url, expectedIdentity: $0.identity, allocated: $0.allocated, requiresCopy: stays.url) }
            } ?? []
        }
        review = DuplicateReview(
            items: items, run: RemovalRun(mode: hardcore.mode, urls: items.map(\.url), support: support), cloudCount: items.count { support.isInCloud($0.url) }
        )
    }

    /// "Delete Permanently" after the restore point failed: go on without one.
    func confirmWithoutRestorePoint() async {
        review?.run.restorePointProblem = nil
        review?.run.goesOnWithoutRestorePoint = true
        await confirmReview()
    }

    /// Every file is compared once more before it moves, which takes a while for big ones. What has moved stays moved.
    func stopReview() {
        review?.isStopped = true
        removal?.cancel()
    }

    func confirmReview() async {
        guard let pending = review, pending.canConfirm, pending.report == nil, !pending.isWorking, pending.run.restorePointProblem == nil else { return }
        review?.isWorking = true
        review?.isStopped = false
        defer { review.ifStill(pending.id) { $0.isWorking = false } }
        guard let run = await support.makeRestorePoint(in: self, \.review) else { return }
        let (report, freed) = await support.measuring(run.mode, pending.items.map(\.url)) {
            let work = Task {
                await trash?.remove(pending.items, mode: run.mode, cloudConfirmed: pending.cloudConfirmed, restorePoint: run.restorePoint)
                    ?? TrashReport(batch: UUID(), outcomes: pending.items.map { .refused($0.url, .notImplemented) })
            }
            removal = work
            if review?.isStopped == true { work.cancel() }
            return await work.value
        }
        let gone = Set(report.outcomes.filter(\.leftItsPlace).map(\.url))
        // Also what someone else took away meanwhile, most of all the file that was to stay: with it in the list, the next
        // try is refused for the same reason.
        let away = await Task.detached {
            Set(pending.items.filter { !gone.contains($0.url) }.flatMap { [$0.url, $0.requiresCopy].compactMap(\.self) }.filter { FileIdentity(url: $0) == nil })
        }.value
        for index in groups.indices { groups[index].files.removeAll { gone.contains($0.url) || away.contains($0.url) } }
        groups.removeAll { $0.files.count < 2 }
        selection.formIntersection(groups.flatMap { $0.files.map(\.url) })
        // One stays, also where the one that was to is gone.
        for group in groups where group.files.allSatisfy(isChecked) { selection.remove(group.files[0].url) }
        onMoved(Array(gone))
        review.ifStill(pending.id) {
            $0.run.freed = freed
            $0.report = report
        }
    }
}

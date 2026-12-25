import Foundation
#if canImport(ImageIO)
import ImageIO
#endif
import MacontrolCore
@testable import MacontrolUI
import Safety
import Testing

/// How things leave the Cosmos view after a Move to Trash.
nonisolated struct CosmosFallTests {
    private static func layout(_ tree: ScanTree, _ focus: Int, _ version: Int, _ size: (width: Int, height: Int, pixel: Int)) throws -> MapLayout {
        try MapLayoutBuilder.build(tree, LayoutKey(treeVersion: version, focus: focus, style: .cosmos, width: size.width, height: size.height, scale: 2, pixel: size.pixel))
    }

    /// Removes `count` folders, or files, of the folder at `level` of a tree that has every scale.
    static func fall(level: Int, folders: Bool, count: Int = 1, size: (width: Int, height: Int, pixel: Int) = (880, 500, 4)) throws -> CosmosFall? {
        var (tree, way, _) = CosmosAndroidTests.tree()
        guard level < way.count else { return nil }
        let old = try layout(tree, way[level], 0, size), picture = try #require(old.picture)
        let gone = picture.things.compactMap(\.node).filter { tree.isExpandable($0) == folders }.dropFirst(folders && count == 1 ? 1 : 0).prefix(count)
        guard !gone.isEmpty else { return nil }
        for node in gone { tree.removeSubtree(at: node) }
        return CosmosFall(before: old, after: try layout(tree, way[level], 1, size), in: tree, start: 100)
    }

    @Test(arguments: 0..<12) func everyScaleHasItsAct(level: Int) throws {
        let acts: [(folder: CosmosAct, file: CosmosAct)] = [
            (.cat, .machineMoon), (.visitor, .machineMoon), (.fleet, .fleet), (.laser, .laser), (.laser, .laser), (.laser, .laser),
            (.laser, .laser), (.wreckers, .wreckers), (.movers, .movers), (.movers, .movers), (.movers, .movers), (.press, .press),
        ]
        for folders in [true, false] {
            // The room at the end has files only.
            guard let fall = try Self.fall(level: level, folders: folders) else { #expect(folders && level == 11); continue }
            #expect(fall.before.scale.rawValue == level)
            #expect(fall.targets.map(\.act) == [folders ? acts[level].folder : acts[level].file])
        }
    }

    /// It begins with the picture before and ends with the one after, and there is a frame for every moment between, also
    /// in a tiny terminal and with many things at once.
    @Test(arguments: 0..<12) func everyFrameCanBeDrawn(level: Int) throws {
        for size in [(width: 880, height: 500, pixel: 4), (width: 480, height: 256, pixel: 8), (width: 90, height: 40, pixel: 8), (width: 130, height: 900, pixel: 8)] {
            for (folders, count) in [(true, 1), (false, 1), (true, 9), (false, 20)] {
                guard let fall = try Self.fall(level: level, folders: folders, count: count, size: size) else { continue }
                #expect(fall.frame(at: 100) == fall.before.colors)
                for step in stride(from: 0.0, to: fall.duration, by: size.width == 480 ? 0.05 : 0.31) { #expect(fall.frame(at: 100 + step)?.count == fall.before.colors.count) }
                let last = try #require(fall.frame(at: fall.end - 0.001))
                #expect(zip(last, fall.after.colors).count { $0 != $1 } < last.count / 50, "\(fall.before.scale), \(size)")
                #expect(fall.frame(at: fall.end) == nil)
            }
        }
    }

    /// While the review sheet is open nothing plays behind it.
    @Test func aHeldActWaits() throws {
        var fall = try #require(try Self.fall(level: 0, folders: true))
        fall.start = .infinity
        #expect(fall.isHeld && fall.frame(at: 1e9) == fall.before.colors)
    }

    /// The act waits for the review sheet, plays when it closes, and a click ends it.
    @MainActor @Test func theActPlaysWhenTheSheetCloses() async throws {
        let model = DiskMapFixtures.model(DiskMapFixtures.mixed()), tree = try #require(model.tree)
        func key() -> LayoutKey { LayoutKey(treeVersion: model.treeVersion, focus: ScanTree.root, style: .cosmos, width: 480, height: 256, scale: 2, pixel: 8) }
        func remove(_ node: Int) async {
            model.stage(node)
            model.beginReview()
            model.apply(TrashReport(batch: UUID(), outcomes: [.trashed(original: tree.url(of: node), trashedTo: URL(fileURLWithPath: "/.Trash/x"))]))
            await model.prepareLayout(key(), isAnimated: true)
        }
        await model.prepareLayout(key(), isAnimated: true)
        let nodes = try #require(model.layout?.picture).things.compactMap(\.node)
        #expect(model.fall == nil && nodes.count > 1)
        await remove(nodes[0])
        #expect(model.fall?.isHeld == true && !model.isMoving)
        model.skipFall()
        #expect(model.fall != nil, "a held act was skipped")
        model.review = nil
        #expect(model.fall?.isHeld == false && model.isMoving)
        model.skipFall()
        #expect(model.fall == nil && !model.isMoving)

        // Left alone, it ends by itself.
        await remove(nodes[1])
        model.review = nil
        let end = try #require(model.fall?.end)
        while model.fall != nil, MapClock.now < end + 20 { try await Task.sleep(for: .milliseconds(50)) }
        #expect(model.fall == nil)
    }

    /// A key that ends the act does nothing else: Space would put whatever the cursor is on in the Discard Pile.
    @MainActor @Test func theKeyThatSkipsDoesNothingElse() async throws {
        let ui = TerminalUI(model: .demo(selection: .diskMap)), model = ui.model.diskMap, tree = try #require(model.tree)
        model.pile = DiscardPile { _ in nil }
        func layOut() async { await model.prepareLayout(LayoutKey(treeVersion: model.treeVersion, focus: ScanTree.root, style: .cosmos, width: 480, height: 256, scale: 2, pixel: 8), isAnimated: true) }
        await layOut()
        let picture = try #require(model.layout?.picture), node = try #require(picture.things.first?.node)
        model.stage(node)
        model.apply(TrashReport(batch: UUID(), outcomes: [.trashed(original: tree.url(of: node), trashedTo: URL(fileURLWithPath: "/.Trash/x"))]))
        await layOut()
        _ = ui.render(columns: 120, rows: 40)
        #expect(model.isFalling)
        ui.press(.character(" "))
        #expect(!model.isFalling && model.pile.items.isEmpty)
        _ = ui.render(columns: 120, rows: 40)
        ui.press(.character(" "))
        #expect(!model.pile.items.isEmpty, "the test would pass with a key that does nothing at all")
    }

    /// Set COSMOS_TIMES to print how long the start and the frames take. Only a release build says anything.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["COSMOS_TIMES"] != nil)) func times() throws {
        for (level, folders) in [(0, true), (0, false), (1, true), (2, true), (3, true), (5, true), (7, true), (9, true), (11, false)] {
            for size in [(width: 1_072, height: 608, pixel: 4), (width: 3_000, height: 1_800, pixel: 4)] {
                for count in [1, 9] {
                    let clock = ContinuousClock()
                    guard let fall = try Self.fall(level: level, folders: folders, count: count, size: size) else { continue }
                    let start = clock.measure { _ = CosmosFall(before: fall.before, after: fall.after, gone: fall.targets.map(\.thing), start: 0, seed: 1) }
                    let frames = stride(from: 0.05, to: fall.duration, by: 0.1).map { time in clock.measure { _ = fall.frame(at: 100 + time) } }.sorted()
                    print("TIME", fall.targets[0].act, "\(fall.before.width)x\(fall.before.height)", count, "start", start, "median", frames[frames.count / 2], "worst", frames[frames.count - 1])
                }
            }
        }
    }

    #if canImport(ImageIO)
    /// Set COSMOS_ACTS to a folder to get each act as a sheet of twelve pictures.
    @MainActor @Test(.enabled(if: ProcessInfo.processInfo.environment["COSMOS_ACTS"] != nil)) func writeSheets() throws {
        let folder = URL(fileURLWithPath: try #require(ProcessInfo.processInfo.environment["COSMOS_ACTS"]))
        for (name, level, folders) in [("cat", 0, true), ("moon", 0, false), ("visitor", 1, true), ("fleet", 2, true), ("laser-continent", 3, true), ("laser-city", 5, true), ("wreckers", 7, true), ("movers", 9, true), ("press", 11, false)] {
            guard let fall = try Self.fall(level: level, folders: folders, size: (1_040, 600, 2)) else { continue }
            let width = fall.before.width, height = fall.before.height, columns = 3, rows = 4
            var sheet = [UInt32](repeating: 0, count: width * height * columns * rows)
            for index in 0..<columns * rows {
                let pixels = fall.frame(at: 100 + fall.duration * (Double(index) + 0.5) / Double(columns * rows)) ?? []
                for y in 0..<height { for x in 0..<width { sheet[(index / columns * height + y) * width * columns + index % columns * width + x] = pixels[y * width + x] } }
            }
            let image = try #require(CosmosImage.image(sheet, width: width * columns, height: height * rows, isOverlay: false))
            let file = try #require(CGImageDestinationCreateWithURL(folder.appendingPathComponent(name + ".png") as CFURL, "public.png" as CFString, 1, nil))
            CGImageDestinationAddImage(file, image, nil)
            #expect(CGImageDestinationFinalize(file))
        }
    }
    #endif
}

import CoreGraphics
import Foundation
import MacontrolCore
@testable import MacontrolUI
import Testing

/// What you see before and after a click is the same place: every folder has a door in the picture around it, and the
/// flight through it starts and ends on the two still pictures.
nonisolated struct CosmosTests {
    /// A window, a small terminal and a large one.
    static let sizes = [(width: 1_072, height: 608, pixel: 8), (480, 320, 8), (880, 480, 4)]

    private static func layout(_ tree: ScanTree, _ focus: Int, _ size: (width: Int, height: Int, pixel: Int)) throws -> MapLayout {
        try MapLayoutBuilder.build(tree, LayoutKey(treeVersion: 0, focus: focus, style: .cosmos, width: size.width, height: size.height, scale: 2, pixel: size.pixel))
    }

    @Test(arguments: sizes.indices)
    func everyFolderHasADoorAndTheFlightJoinsBothPictures(sizeIndex: Int) throws {
        let tree = ScanTree.demo(), size = Self.sizes[sizeIndex]
        var checked = 0
        var waiting = [ScanTree.root]
        while let folder = waiting.popLast(), checked < 120 {
            let layout = try Self.layout(tree, folder, size), picture = try #require(layout.picture)
            for thing in picture.things {
                guard let node = thing.node, tree.isExpandable(node) else { continue }
                waiting.append(node)
                let door = picture.door(to: node), place = "\(tree.name(of: node)) in a \(picture.scale)"
                #expect(door.scaleX > 0 && door.scaleX < 1.02 && door.scaleY > 0 && door.scaleY < 1.02, "\(place)")
                #expect(door.x >= 0 && door.x <= Double(picture.width) && door.y >= 0 && door.y <= Double(picture.height), "\(place)")
                let inner = try #require(try Self.layout(tree, node, size).picture)
                let zoom = CosmosZoom(outer: picture, inner: inner, node: node), pixels = picture.colors.count
                #expect(zip(zoom.frame(at: 0), picture.colors).count { $0 != $1 } < pixels / 100, "\(place)")
                #expect(zip(zoom.frame(at: 1), inner.colors).count { $0 != $1 } < pixels * 3 / 100, "\(place)")
                checked += 1
            }
        }
        #expect(checked > 20)
    }

    /// Every folder and file is in the picture or in "smaller items", and can be clicked where it is drawn.
    @Test func everyThingCanBeClicked() throws {
        let tree = ScanTree.demo()
        for folder in 0..<tree.count where tree.isExpandable(folder) {
            let layout = try Self.layout(tree, folder, Self.sizes[0]), picture = try #require(layout.picture)
            let pixel = layout.key.pixel
            var clicked = Set<Int>()
            for y in 0..<picture.height {
                for x in 0..<picture.width {
                    if let thing = layout.element(at: CGPoint(x: x * pixel + 1, y: y * pixel + 1)) { clicked.insert(thing) }
                }
            }
            for index in picture.things.indices {
                let name = picture.things[index].name
                #expect(clicked.contains(index), "\(name) in \(tree.name(of: folder)), a \(picture.scale.title)")
            }
        }
    }

    /// The bug it catches: a window is rarely a whole number of picture pixels wide, and the pointer on the strip that is
    /// left at its right or lower edge, or just outside, ended the app.
    @Test func thePointerCanBeAnywhere() throws {
        let tree = ScanTree.demo()
        for size: (width: Int, height: Int, pixel: Int) in [(1_075, 613, 8), (1_079, 615, 8), (883, 483, 4), (90, 90, 8)] {
            for folder in 0..<tree.count where tree.isExpandable(folder) {
                let layout = try Self.layout(tree, folder, size)
                for x in stride(from: -60, through: size.width + 60, by: 5) {
                    for y in [-60, -1, 0, size.height / 2, size.height - 1, size.height, size.height + 9, size.height + 60] {
                        let thing = layout.element(at: CGPoint(x: x, y: y))
                        #expect(thing.map(layout.elements.indices.contains) ?? true)
                    }
                }
                for y in -60...size.height + 60 { _ = layout.element(at: CGPoint(x: size.width, y: y)) }
                let picture = try #require(layout.picture)
                #expect(picture.thing(x: picture.width + 4, y: picture.height / 2) == nil)
            }
        }
    }

    /// The same folder is the same place every time.
    @Test func aPictureNeverChanges() throws {
        let tree = ScanTree.demo()
        let first = try Self.layout(tree, 1, Self.sizes[0]).picture, second = try Self.layout(tree, 1, Self.sizes[0]).picture
        #expect(first?.colors == second?.colors)
        #expect(first?.owners == second?.owners)
    }

    /// A size nobody plans for must not crash: one cell, a thin strip, a huge screen.
    @Test func oddSizesAreDrawn() throws {
        let tree = ScanTree.demo()
        for size in [(8, 16, 8), (40, 400, 8), (900, 48, 8), (3_200, 2_000, 8), (90, 90, 4)] {
            for folder in 0..<tree.count where tree.isExpandable(folder) && folder % 3 == 0 { _ = try Self.layout(tree, folder, size) }
        }
    }

    @Test func labelsNeverCoverEachOther() throws {
        let tree = ScanTree.demo(), metrics = CosmosLabel.Metrics(letter: 1, line: 1, width: { text, _ in Double(text.count) }, fit: { text, _, width in String(text.prefix(max(1, Int(width)))) })
        for folder in 0..<tree.count where tree.isExpandable(folder) {
            let picture = try #require(try Self.layout(tree, folder, Self.sizes[0]).picture), size = CGSize(width: 134, height: 38)
            for chosen in [nil, 0] {
                let labels = CosmosLabel.place(on: picture, in: size, chosen: chosen, hovered: nil, metrics: metrics).filter { $0.rows.first?.isName == true }
                #expect(!labels.isEmpty || picture.things.isEmpty, "\(tree.name(of: folder))")
                for (index, label) in labels.enumerated() {
                    #expect(CGRect(origin: .zero, size: size).contains(label.frame), "\(label.rows)")
                    #expect(!labels[..<index].contains { $0.frame.intersects(label.frame) }, "\(tree.name(of: folder)): \(label.rows)")
                }
            }
        }
    }
}

/// The camera that all three styles share.
nonisolated struct MapMotionTests {
    /// Out to the folder that holds both, then in; and the same way back.
    @Test func aTripPassesEveryFolderBetween() {
        let tree = DiskMapFixtures.chain(depth: 6)
        let trip = MapTrip(from: .at(1), to: 4, in: tree, start: 10), back = MapTrip(from: .at(4), to: 1, in: tree, start: 10)
        #expect(trip.folders == [1, 2, 3, 4] && back.folders == trip.folders)
        #expect(trip.position(at: 10) == .between(outer: 1, inner: 2, way: 0))
        #expect(back.position(at: 10) == .between(outer: 3, inner: 4, way: 1))
        #expect(trip.position(at: 10.001 + trip.duration) == .at(4))
        // Halfway is halfway in both directions.
        guard case .between(let outer, let inner, let way) = trip.position(at: 10 + trip.duration / 2) else { return #expect(Bool(false)) }
        #expect(outer == 2 && inner == 3 && abs(way - 0.5) < 1e-6)
    }

    /// Changing direction in the middle continues from where the camera is.
    @Test func aTripCanTurnAround() {
        let tree = DiskMapFixtures.chain(depth: 6)
        let trip = MapTrip(from: .at(1), to: 2, in: tree, start: 0), now = trip.duration * 0.4
        let place = trip.position(at: now)
        let back = MapTrip(from: place, to: 1, in: tree, start: now), onward = MapTrip(from: place, to: 3, in: tree, start: now)
        #expect(back.position(at: now) == place && onward.position(at: now) == place)
        #expect(back.position(at: now + back.duration + 0.001) == .at(1) && onward.position(at: now + onward.duration + 0.001) == .at(3))
    }

    /// The clicked piece fills the view at the end, and the inner map starts on it.
    @Test(arguments: [MapStyle.sunburst, .treemap])
    func theClickedPieceBecomesTheView(style: MapStyle) throws {
        let tree = ScanTree.demo()
        let outer = try MapLayoutBuilder.build(tree, DiskMapFixtures.key(style)), folder = try #require(outer.topLevel.compactMap { outer.elements[$0].node }.first(where: tree.isExpandable))
        let inner = try MapLayoutBuilder.build(tree, DiskMapFixtures.key(style, focus: folder)), piece = try #require(outer.elements.first { $0.node == folder })
        let end = MapCamera.between(outer: outer, inner: inner, way: 1), start = MapCamera.between(outer: outer, inner: inner, way: 0)
        switch piece.shape {
        case .tile(let tile):
            #expect(abs(end.outer.tile(tile).width - outer.size.width) < 1e-6 && abs(start.outer.tile(tile).width - tile.width) < 1e-6)
            #expect(tile.insetBy(dx: -1e-6, dy: -1e-6).contains(start.inner.tile(CGRect(origin: .zero, size: inner.size))))
            #expect(abs(end.inner.tile(CGRect(x: 10, y: 10, width: 5, height: 5)).minX - 10) < 1e-6)
        case .wedge(let from, let to):
            let whole = try #require(end.outer.wedge(start: from, end: from + (to - from) * 0.999_999, depth: 1))
            #expect(whole.start < 1e-3 && whole.end > 2 * .pi - 1e-3)
            let first = try #require(start.inner.wedge(start: 0, end: 2 * .pi, depth: 0))
            #expect(abs(first.start - from) < 1e-6 && abs(first.end - to) < 1e-6)
        case .place: Issue.record("not a place")
        }
        #expect(start.innerOpacity == 0 && end.innerOpacity == 1 && start.outerOpacity == 1 && end.outerOpacity == 0)
    }

    @MainActor @Test func openingAFolderFliesThereAndTestsSeeNoFlight() async throws {
        let model = DiskMapModel.demo()
        model.style = .cosmos
        await model.prepareLayout(model.layoutKey(width: 640, height: 480, scale: 2), isAnimated: true)
        #expect(model.flight == nil, "nothing to fly from")
        let tree = try #require(model.tree), folder = try #require(tree.children(of: ScanTree.root).first(where: tree.isExpandable))
        model.open(.node(folder))
        await model.prepareLayout(model.layoutKey(width: 640, height: 480, scale: 2), isAnimated: true)
        #expect(model.flight?.trip.goal == folder && model.isMoving)
        #expect(model.flight?.layouts[ScanTree.root] != nil && model.flight?.layouts[folder] != nil)
        model.goUp()
        await model.prepareLayout(model.layoutKey(width: 640, height: 480, scale: 2))
        #expect(model.flight == nil && !model.isMoving && model.layout?.key.focus == ScanTree.root)
    }
}

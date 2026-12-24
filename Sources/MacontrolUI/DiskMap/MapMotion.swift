import CoreGraphics
import Foundation
import MacontrolCore

/// Seconds on the clock that animations use.
nonisolated enum MapClock {
    static var now: Double { Date().timeIntervalSinceReferenceDate }
}

/// The way from one folder to another, through every folder between them: out to the one that holds both, then in.
/// Going in and coming out are the same trip played both ways, and a trip can start in the middle of another one.
nonisolated struct MapTrip: Sendable {
    enum Position: Equatable, Sendable {
        case at(Int)
        /// `way` of the distance from `outer` to `inner`, which is a folder in it.
        case between(outer: Int, inner: Int, way: Double)
    }

    private struct Leg { let outer, inner: Int, from, to: Double }

    let goal: Int
    let start: Double
    private let legs: [Leg]
    private let length: Double

    /// Times are in seconds.
    init(from position: Position, to goal: Int, in tree: ScanTree, start: Double) {
        var legs: [Leg] = []
        var place: Int
        switch position {
        case .at(let node): place = node
        case .between(let outer, let inner, let way):
            let goesIn = tree.path(to: goal).contains(inner)
            legs.append(Leg(outer: outer, inner: inner, from: way, to: goesIn ? 1 : 0))
            place = goesIn ? inner : outer
        }
        let path = tree.path(to: goal)
        while !path.contains(place), let parent = tree.parent(of: place) {
            legs.append(Leg(outer: parent, inner: place, from: 1, to: 0))
            place = parent
        }
        for node in path.drop(while: { $0 != place }).dropFirst() {
            legs.append(Leg(outer: place, inner: node, from: 0, to: 1))
            place = node
        }
        (self.goal, self.start, self.legs) = (goal, start, legs)
        length = legs.reduce(0) { $0 + abs($1.to - $1.from) }
    }

    var duration: Double { length == 0 ? 0 : min(2, 0.4 + 0.32 * length) }
    var folders: Set<Int> { Set(legs.flatMap { [$0.outer, $0.inner] }) }

    func position(at time: Double) -> Position {
        let share = duration > 0 ? (time - start) / duration : 1
        guard share < 1 else { return .at(goal) }
        // Slow at both ends.
        let eased = share < 0.5 ? 4 * pow(max(share, 0), 3) : 1 - pow(2 - 2 * share, 3) / 2
        var left = eased * length
        for leg in legs {
            let distance = abs(leg.to - leg.from)
            if left <= distance {
                return .between(outer: leg.outer, inner: leg.inner, way: leg.from + (leg.to - leg.from) * (distance > 0 ? left / distance : 1))
            }
            left -= distance
        }
        return .at(goal)
    }
}

/// A trip with the layouts of the folders it passes.
nonisolated struct MapFlight: Sendable {
    let trip: MapTrip
    let layouts: [Int: MapLayout]

    enum Frame: Sendable {
        case still(MapLayout)
        case between(outer: MapLayout, inner: MapLayout, way: Double)
    }

    /// What to show; nil when the trip is over.
    func frame(at time: Double) -> Frame? {
        switch trip.position(at: time) {
        case .at: nil
        case .between(let outer, let inner, let way):
            if let outer = layouts[outer], let inner = layouts[inner] { .between(outer: outer, inner: inner, way: way) } else { nil }
        }
    }
}

/// Where a layout's elements are while the camera is between two folders. The inner layout starts exactly on the piece
/// of the outer one that was clicked, and that piece grows until it fills the view.
nonisolated struct MapCamera: Equatable, Sendable {
    /// Sunburst: the angles that fill the circle, how many rings have moved into the hole, and a ring's width.
    var angles: (start: Double, end: Double) = (0, 2 * .pi)
    /// Angles of this layout, before `angles`, are shares of this part of the outer circle.
    var part: (start: Double, end: Double) = (0, 2 * .pi)
    var shift = 0.0
    var ringWidth: Double
    /// Treemap: `from` in the layout is drawn at `to`.
    var from = CGRect(x: 0, y: 0, width: 1, height: 1)
    var to = CGRect(x: 0, y: 0, width: 1, height: 1)

    static func == (left: MapCamera, right: MapCamera) -> Bool {
        left.angles == right.angles && left.part == right.part && left.shift == right.shift && left.ringWidth == right.ringWidth && left.from == right.from && left.to == right.to
    }

    static func still(_ layout: MapLayout) -> MapCamera { MapCamera(ringWidth: ringWidth(layout)) }
    private static func ringWidth(_ layout: MapLayout) -> Double { (1 - MapLayout.holeRadius) / Double(max(layout.ringCount, 1)) }

    static func between(outer: MapLayout, inner: MapLayout, way: Double) -> (outer: MapCamera, inner: MapCamera, outerOpacity: Double, innerOpacity: Double) {
        func mid(_ a: Double, _ b: Double) -> Double { a + (b - a) * way }
        let folder = outer.topLevel.first { outer.elements[$0].node == inner.key.focus || outer.elements[$0].holds(inner.key.focus) }
        let width = mid(ringWidth(outer), ringWidth(inner))
        var outerCamera = MapCamera(ringWidth: width), innerCamera = MapCamera(ringWidth: width)
        switch folder.map({ outer.elements[$0].shape }) {
        case .wedge(let start, let end):
            outerCamera.angles = (mid(0, start), mid(2 * .pi, end))
            innerCamera.angles = outerCamera.angles
            innerCamera.part = (start, end)
            (outerCamera.shift, innerCamera.shift) = (way, way - 1)
        case .tile(let tile):
            let full = CGRect(origin: .zero, size: outer.size), inset = MapLayoutBuilder.inset, header = MapLayoutBuilder.headerHeight
            func mid(_ a: CGRect, _ b: CGRect) -> CGRect {
                CGRect(
                    x: a.minX + (b.minX - a.minX) * way, y: a.minY + (b.minY - a.minY) * way,
                    width: a.width + (b.width - a.width) * way, height: a.height + (b.height - a.height) * way
                )
            }
            let content = CGRect(x: tile.minX + inset, y: tile.minY + header, width: max(1, tile.width - 2 * inset), height: max(1, tile.height - header - inset))
            (outerCamera.from, outerCamera.to) = (tile, mid(tile, full))
            (innerCamera.from, innerCamera.to) = (CGRect(origin: .zero, size: inner.size), mid(content, full))
        case .place, nil: break
        }
        // The folder you enter ends in the hole of the sunburst, which is empty when you are there.
        return (outerCamera, innerCamera, 1 - Pixel.smooth(0.7, 1, way), Pixel.smooth(0.1, 0.7, way))
    }

    /// Angles and normalized radii of a wedge; nil when none of it is in view.
    func wedge(start: Double, end: Double, depth: Int) -> (start: Double, end: Double, inner: Double, outer: Double)? {
        func turned(_ angle: Double) -> Double {
            let outer = part.start + angle / (2 * .pi) * (part.end - part.start)
            return Pixel.clamp((outer - angles.start) / max(angles.end - angles.start, 1e-12), 0, 1) * 2 * .pi
        }
        func radius(_ ring: Double) -> Double { ring < 0 ? MapLayout.holeRadius * max(0, 1 + ring) : min(1, MapLayout.holeRadius + ring * ringWidth) }
        let start = turned(start), end = turned(end), inner = radius(Double(depth) - shift), outer = radius(Double(depth + 1) - shift)
        return end - start > 1e-6 && outer - inner > 1e-6 ? (start, end, inner, outer) : nil
    }

    func tile(_ rect: CGRect) -> CGRect {
        let scaleX = to.width / from.width, scaleY = to.height / from.height
        return CGRect(x: to.minX + (rect.minX - from.minX) * scaleX, y: to.minY + (rect.minY - from.minY) * scaleY, width: rect.width * scaleX, height: rect.height * scaleY)
    }
}

/// Things that went to the Trash burn out where they stood; then the rest moves together.
nonisolated struct CosmosFall: Sendable {
    static let duration = 1.1
    let before: CosmosPicture
    let after: CosmosPicture
    let gone: Set<Int>
    let start: Double

    /// Nil when nothing in the picture is gone.
    init?(before: MapLayout, after: MapLayout, in tree: ScanTree, start: Double) {
        guard let old = before.picture, let new = after.picture, old.width == new.width, old.height == new.height else { return nil }
        gone = Set(old.things.indices.filter { index in old.things[index].node.map(tree.isRemoved) ?? false })
        guard !gone.isEmpty else { return nil }
        (self.before, self.after, self.start) = (old, new, start)
    }

    /// The pixels; nil when it is over.
    func frame(at time: Double) -> [UInt32]? {
        let share = max(0, (time - start) / Self.duration)
        guard share < 1 else { return nil }
        let next = Pixel.smooth(0.62, 1, share), glow = Pixel.smooth(0, 0.25, share) * 0.6
        return before.colors.indices.map { index in
            var color = before.colors[index]
            if gone.contains(Int(before.owners[index])), !before.backdrop[index] {
                let burn = (share - Pixel.random(index % before.width, index / before.width, 9) * 0.45 - 0.12) / 0.2
                color = burn < 0 ? Pixel.mix(color, 0xff8a4a, glow) : burn < 1 ? Pixel.mix(0xffc27a, 0x2a1310, burn) : Pixel.mix(color, 0x0a0c14, 0.8)
            }
            return next > 0 ? Pixel.mix(color, after.colors[index], next) : color
        }
    }
}

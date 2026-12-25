import Foundation
import MacontrolCore

/// How a thing leaves the Cosmos view. Each scale has its own way: a press for a box, movers for a room, a wrecking ball
/// for a building, a laser for a city, a fleet for a planet, a machine moon for a sun, a visitor for a star system and a
/// cat for a galaxy.
nonisolated enum CosmosAct: CaseIterable, Sendable {
    case press, movers, wreckers, laser, fleet, machineMoon, visitor, cat

    /// `scale` is the picture's, and the thing is one step closer.
    init(for thing: CosmosThing, in scale: CosmosScale) {
        self = switch scale {
        case .universe: thing.isFolder ? .cat : .machineMoon
        case .galaxy: thing.isFolder ? .visitor : .machineMoon
        case .starSystem: .fleet
        case .planet, .continent, .country, .city: .laser
        case .neighbourhood: .wreckers
        case .building, .floor, .flat: .movers
        case .room: .press
        }
    }

    var duration: Double {
        switch self {
        case .press: 1.7
        case .movers: 4.1
        case .wreckers: 6
        case .laser: 5.6
        case .fleet: 5
        case .machineMoon: 5.2
        case .visitor: 5.6
        case .cat: 2.6
        }
    }
}

/// Things that went to the Trash leave, each in the way of its scale; then the rest shares the room they left.
nonisolated struct CosmosFall: Sendable {
    /// A thing on its way out.
    struct Target: Sendable {
        let thing: Int
        let act: CosmosAct
        /// Both ends included.
        let x: ClosedRange<Int>, y: ClosedRange<Int>
        /// Seconds after the start.
        let delay: Double
        let seed: Int

        var width: Double { Double(x.count) }
        var height: Double { Double(y.count) }
        var centerX: Double { Double(x.lowerBound) + width / 2 }
        var centerY: Double { Double(y.lowerBound) + height / 2 }
        var radius: Double { max(width, height) / 2 }
    }

    /// So many get an act of their own. The rest burns out while they play.
    static let mostTargets = 3
    static let settling = 0.8

    let before: CosmosPicture
    let after: CosmosPicture
    let targets: [Target]
    /// `before` without the things that go.
    let cleared: [UInt32]
    /// Infinity while a question still covers the map.
    var start: Double
    private let isGone: [Bool]
    private let burning: Set<Int>
    private let acts: Double
    /// Where the things that stay were and will be, inside a house.
    private let moves: [(from: Target, to: Target)]

    var duration: Double { acts + Self.settling }
    var end: Double { start + duration }
    var isHeld: Bool { start == .infinity }

    /// Nil when nothing in the picture is gone.
    init?(before: MapLayout, after: MapLayout, in tree: ScanTree, start: Double) {
        guard let old = before.picture, let new = after.picture else { return nil }
        self.init(before: old, after: new, gone: old.things.indices.filter { index in old.things[index].node.map(tree.isRemoved) ?? false }, start: start, seed: Int(MapClock.now * 1_000) & 0xffff)
    }

    init?(before old: CosmosPicture, after new: CosmosPicture, gone: [Int], start: Double, seed: Int) {
        guard !gone.isEmpty, old.width == new.width, old.height == new.height else { return nil }
        let old = Self.dressed(old, gone)
        (before, after, self.start) = (old, new, start)
        func target(_ thing: Int, in picture: CosmosPicture, _ bounds: [Bounds?], delay: Double = 0) -> Target? {
            bounds[thing].map { Target(thing: thing, act: CosmosAct(for: picture.things[thing], in: picture.scale), x: $0.x, y: $0.y, delay: delay, seed: seed + thing * 31) }
        }
        let places = Self.bounds(old), newPlaces = Self.bounds(new)
        // The things are sorted by size, so the biggest ones get the acts.
        targets = gone.prefix(Self.mostTargets).enumerated().compactMap { target($1, in: old, places, delay: Double($0) * 0.3) }
        acts = targets.map { $0.delay + $0.act.duration }.max() ?? 0.6
        burning = Set(gone).subtracting(targets.map(\.thing))
        let isGone = old.things.indices.map(Set(gone).contains)
        self.isGone = isGone
        cleared = Self.clear(old, isGone)
        moves = old.scale.rawValue < CosmosScale.building.rawValue ? [] : old.things.indices.compactMap { index in
            guard !isGone[index], let match = new.things.firstIndex(where: { old.things[index].node == nil ? $0.node == nil : $0.node == old.things[index].node }),
                  let from = target(index, in: old, places), let to = target(match, in: new, newPlaces) else { return nil }
            return (from, to)
        }
    }

    private typealias Bounds = (x: ClosedRange<Int>, y: ClosedRange<Int>)

    /// `CosmosPicture.bounds(of:)` for all things, in one look at the picture.
    private static func bounds(_ picture: CosmosPicture) -> [Bounds?] {
        var bounds = [Bounds?](repeating: nil, count: picture.things.count)
        for y in 0..<picture.height {
            for x in 0..<picture.width {
                let owner = Int(picture.owners[y * picture.width + x])
                guard bounds.indices.contains(owner) else { continue }
                guard let old = bounds[owner] else { bounds[owner] = (x...x, y...y); continue }
                if !old.x.contains(x) || y > old.y.upperBound { bounds[owner] = (min(old.x.lowerBound, x)...max(old.x.upperBound, x), old.y.lowerBound...y) }
            }
        }
        return bounds
    }

    /// The picture where things also own what belongs to them and is not part of what a click hits: the trees and masts
    /// on a building's roof, the air around a planet.
    private static func dressed(_ picture: CosmosPicture, _ gone: [Int]) -> CosmosPicture {
        guard picture.scale == .neighbourhood || picture.scale == .starSystem else { return picture }
        var picture = picture
        let width = picture.width
        for thing in gone {
            guard let bounds = picture.bounds(of: thing) else { continue }
            guard picture.scale == .neighbourhood else {
                let radius = Double(max(bounds.x.count, bounds.y.count)) / 2, more = max(2, radius * 0.2), reach = radius + more
                let middleX = Double(bounds.x.lowerBound + bounds.x.upperBound) / 2, middleY = Double(bounds.y.lowerBound + bounds.y.upperBound) / 2
                for y in max(0, Int(middleY - reach))...min(picture.height - 1, Int(middleY + reach)) {
                    for x in max(0, Int(middleX - reach))...min(width - 1, Int(middleX + reach)) where picture.owners[y * width + x] < 0 && hypot(Double(x) - middleX, Double(y) - middleY) < reach {
                        picture.owners[y * width + x] = Int16(thing)
                    }
                }
                continue
            }
            let columns = bounds.x, rows = max(0, bounds.y.lowerBound - 14)...bounds.y.upperBound
            var edge: [(x: Int, y: Int)] = rows.flatMap { y in columns.filter { Int(picture.owners[y * width + $0]) == thing }.map { ($0, y) } }
            while let (x, y) = edge.popLast() {
                // Also corner to corner: a tree stands on its trunk.
                for (nextX, nextY) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1), (x - 1, y - 1), (x + 1, y - 1)] where columns.contains(nextX) && rows.contains(nextY) {
                    let index = nextY * width + nextX
                    guard picture.owners[index] < 0, !picture.backdrop[index] else { continue }
                    picture.owners[index] = Int16(thing)
                    edge.append((nextX, nextY))
                }
            }
        }
        return picture
    }

    /// What is behind the things that go: what is around them, mirrored at their edge from all four sides.
    private static func clear(_ picture: CosmosPicture, _ isGone: [Bool]) -> [UInt32] {
        var colors = picture.colors
        let width = picture.width, height = picture.height, isTown = picture.scale == .neighbourhood
        /// The sky has one colour in every row, but for stars and far houses.
        func sky(_ y: Int) -> UInt32 {
            let row = (y * width..<(y + 1) * width).filter { picture.backdrop[$0] && picture.owners[$0] < 0 }.map { picture.colors[$0] }.sorted { $0 & 0xff00 < $1 & 0xff00 }
            return row.isEmpty ? 0x10131c : row[row.count / 2]
        }
        let skies = isTown ? (0..<height).map(sky) : []
        let isMap = picture.scale.rawValue > CosmosScale.starSystem.rawValue && !isTown && picture.scale.rawValue < CosmosScale.building.rawValue
        let isFree = picture.owners.map { $0 < 0 }
        /// How many steps from every pixel to the next free one, if there is one that way.
        func steps(_ dx: Int, _ dy: Int) -> [Int32] {
            var steps = [Int32](repeating: -1, count: isFree.count)
            for place in isFree.indices {
                let index = dx + dy < 0 ? place : isFree.count - 1 - place
                let x = index % width + dx, y = index / width + dy
                guard !isFree[index] else { steps[index] = 0; continue }
                guard x >= 0, y >= 0, x < width, y < height, steps[y * width + x] >= 0 else { continue }
                steps[index] = steps[y * width + x] + 1
            }
            return steps
        }
        let ways = isTown ? [] : [(-1, 0), (1, 0), (0, -1), (0, 1)].map { (dx: $0.0, dy: $0.1, steps: steps($0.0, $0.1)) }
        for index in picture.owners.indices where picture.owners[index] >= 0 && isGone[Int(picture.owners[index])] {
            let x = index % width, y = index / width
            if isTown { colors[index] = skies[y]; continue }
            var sources: [(color: UInt32, weight: Double)] = []
            for way in ways where way.steps[index] > 0 {
                let step = Int(way.steps[index]), column = x + way.dx * step, row = y + way.dy * step
                let mirrorX = column + way.dx * (step - 1), mirrorY = row + way.dy * (step - 1)
                let isInside = mirrorX >= 0 && mirrorY >= 0 && mirrorX < width && mirrorY < height
                let source = isInside && isFree[mirrorY * width + mirrorX] ? mirrorY * width + mirrorX : row * width + column
                sources.append((picture.colors[source], 1 / Double(step)))
            }
            guard var color = sources.first?.color else { colors[index] = 0x10131c; continue }
            var sum = sources[0].weight
            if isMap {
                // The ground keeps its grain: one of the four, the near ones more often.
                var pick = Pixel.random(x, y, 41) * sources.reduce(0) { $0 + $1.weight }
                color = sources.first { pick -= $0.weight; return pick <= 0 }?.color ?? color
            } else {
                for source in sources.dropFirst() {
                    sum += source.weight
                    color = Pixel.mix(color, source.color, source.weight / sum)
                }
            }
            colors[index] = color
        }
        return colors
    }

    /// The pixels; nil when it is over.
    func frame(at time: Double) -> [UInt32]? {
        guard time < end || isHeld else { return nil }
        let time = time - start
        guard time > 0 else { return before.colors }
        let stage = CosmosStage(cleared, width: before.width, height: before.height)
        if time >= acts {
            settle(Pixel.smooth(0, 1, (time - acts) / Self.settling), on: stage)
            return stage.pixels
        }
        if !burning.isEmpty { burn(time / 0.9, on: stage) }
        // What has not begun yet still stands, and behind everything that moves.
        for target in targets where time < target.delay { stage.draw(target, of: before) }
        for target in targets where time >= target.delay && time < target.delay + target.act.duration {
            stage.play(target, at: time - target.delay, of: before)
        }
        return stage.pixels
    }

    private func burn(_ share: Double, on stage: CosmosStage) {
        guard share < 1 else { return }
        for index in before.colors.indices where before.owners[index] >= 0 && burning.contains(Int(before.owners[index])) && !before.backdrop[index] {
            let burn = (share - Pixel.random(index % before.width, index / before.width, 9) * 0.6) / 0.35
            if burn < 1 { stage.pixels[index] = burn < 0 ? before.colors[index] : Pixel.mix(0xffc27a, 0x2a1310, burn) }
        }
    }

    /// The neighbours take the room that is free now. In a house they grow into it.
    private func settle(_ way: Double, on stage: CosmosStage) {
        guard !moves.isEmpty else {
            for index in stage.pixels.indices { stage.pixels[index] = Pixel.mix(cleared[index], after.colors[index], way) }
            return
        }
        // Bare wall, wherever nothing stands while they move.
        let bare = targets.first.map { cleared[Int($0.centerY) * before.width + Int($0.centerX)] } ?? 0x2a2622
        let arrived = Set(moves.map(\.to.thing))
        for index in stage.pixels.indices {
            let owner = Int(before.owners[index])
            let old = owner < 0 || isGone[owner] ? cleared[index] : bare, new = arrived.contains(Int(after.owners[index])) ? bare : after.colors[index]
            stage.pixels[index] = Pixel.mix(old, new, way)
        }
        for (from, to) in moves {
            func between(_ a: Int, _ b: Int) -> Int { Int((Double(a) + Double(b - a) * way).rounded()) }
            let left = between(from.x.lowerBound, to.x.lowerBound), right = max(left, between(from.x.upperBound, to.x.upperBound))
            let top = between(from.y.lowerBound, to.y.lowerBound), bottom = max(top, between(from.y.upperBound, to.y.upperBound))
            for y in top...bottom {
                for x in left...right {
                    let across = (Double(x - left) + 0.5) / Double(right - left + 1), down = (Double(y - top) + 0.5) / Double(bottom - top + 1)
                    let old = (from.y.lowerBound + Int(down * from.height)) * before.width + from.x.lowerBound + Int(across * from.width)
                    let new = (to.y.lowerBound + Int(down * to.height)) * before.width + to.x.lowerBound + Int(across * to.width)
                    // A thing is not always a rectangle.
                    guard Int(after.owners[new]) == to.thing || way < 0.5 && Int(before.owners[old]) == from.thing else { continue }
                    stage.pixels[y * before.width + x] = Pixel.mix(before.colors[old], after.colors[new], way)
                }
            }
        }
    }
}

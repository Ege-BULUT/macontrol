import Foundation
import MacontrolCore

/// How close the Cosmos view stands to a folder. Every folder is exactly one step closer than the one around it.
nonisolated enum CosmosScale: Int, CaseIterable, Sendable {
    case universe, galaxy, starSystem, planet, continent, country, city, neighbourhood, building, floor, flat, room

    var title: String {
        switch self {
        case .universe: "Universe"
        case .galaxy: "Galaxy"
        case .starSystem: "Star system"
        case .planet: "Planet"
        case .continent: "Continent"
        case .country: "Country"
        case .city: "City"
        case .neighbourhood: "Neighbourhood"
        case .building: "Building"
        case .floor: "Floor"
        case .flat: "Flat"
        case .room: "Room"
        }
    }

    /// The scan root's scale. A disk or a home folder is a universe; a small folder starts among the houses, so that
    /// its few levels still end in a room.
    static func start(of tree: ScanTree) -> CosmosScale {
        // Removed nodes keep their parents, so a Move to Trash never changes the answer.
        let isDeep = (0..<tree.count).contains { node in
            guard tree.isExpandable(node) else { return false }
            var node = node, depth = 0
            while depth < 5, let parent = tree.parent(of: node) { (node, depth) = (parent, depth + 1) }
            return depth == 5
        }
        return isDeep ? .universe : .neighbourhood
    }

    /// Below a room there are only rooms.
    func closer(by steps: Int) -> CosmosScale { CosmosScale(rawValue: rawValue + steps) ?? .room }
}

/// One thing in a picture: a file, a folder, or the many small ones together.
nonisolated struct CosmosThing: Sendable {
    let item: MapItem
    let name: String
    let bytes: UInt64
    /// It can be entered.
    let isFolder: Bool
    /// Picks its colours and shapes; the same for the same name at the same depth.
    let seed: Int

    var node: Int? { if case .node(let node) = item { node } else { nil } }
}

/// A folder drawn as a place: small coloured pixels, and which thing each of them belongs to. A window and a terminal
/// show the same picture; each adds the names in its own letters.
nonisolated struct CosmosPicture: Sendable {
    /// Where a name goes, in pixels.
    struct Tag: Sendable {
        let thing: Int
        var x: Double
        var y: Double
        var width: Double
        var isCentered = false
        /// The name lies on the thing itself, which is this high, and is left out when it has no room there.
        var isOnThing = false
        var height: Double?
        var hasPlate = false
        /// Name and size on one line.
        var isOneLine = false
        /// The name breaks into up to three lines.
        var wraps = false
        /// A line leads from here to the name.
        var tick: Double?
        /// The size is shown up here instead of under the name.
        var sizeY: Double?
    }

    /// The way from a thing in this picture to the picture inside it: `x`, `y` here is `innerX`, `innerY` there, which is
    /// drawn `scaleX` by `scaleY` as large here. The camera flies through it.
    struct Door: Sendable, Equatable {
        let thing: Int
        let x, y, innerX, innerY, scaleX, scaleY: Double
    }

    let width: Int
    let height: Int
    let scale: CosmosScale
    /// The scan root's scale.
    let start: CosmosScale
    var things: [CosmosThing] = []
    /// 0xRRGGBB, row by row.
    var colors: [UInt32]
    /// Index in `things`, or -1.
    var owners: [Int16]
    /// Sky, sea and ground, which a zoom brings in after the things on them.
    var backdrop: [Bool]
    var tags: [Tag] = []
    var doors: [Door] = []

    /// Things here have edges of their own to outline; elsewhere a selection gets corner marks.
    var hasOutlines: Bool { scale == .planet || scale == .continent || scale.rawValue >= CosmosScale.neighbourhood.rawValue }

    /// The door to a folder. One that is only part of the "smaller items" is entered where they are.
    func door(to node: Int) -> Door {
        let index = things.firstIndex { $0.node == node }
        if let door = doors.first(where: { $0.thing == index }) { return door }
        let tag = tags.first { $0.thing == index ?? things.count - 1 }
        let middle = (x: Double(width) / 2, y: Double(height) / 2)
        return Door(thing: index ?? -1, x: tag?.x ?? middle.x, y: tag?.y ?? middle.y, innerX: middle.x, innerY: middle.y, scaleX: 0.07, scaleY: 0.07)
    }

    /// The thing at a pixel, or the nearest one within a few pixels, so that small ones can be hit.
    func thing(x: Int, y: Int, reach: Int = 3) -> Int? {
        // The pointer can be right of or below the last pixel: the view is rarely a whole number of them wide.
        func near(_ middle: Int, _ radius: Int, _ limit: Int) -> Range<Int> {
            let low = max(0, middle - radius)
            return low..<max(low, min(limit, middle + radius + 1))
        }
        for radius in 0...reach {
            var best: (thing: Int, distance: Int)?
            for row in near(y, radius, height) {
                for column in near(x, radius, width) {
                    let owner = Int(owners[row * width + column])
                    let distance = (column - x) * (column - x) + (row - y) * (row - y)
                    if owner >= 0, distance < best?.distance ?? .max { best = (owner, distance) }
                }
            }
            if let best { return best.thing }
        }
        return nil
    }

    /// The pixels around a thing: x and y ranges, both ends included.
    func bounds(of thing: Int) -> (x: ClosedRange<Int>, y: ClosedRange<Int>)? {
        var left = width, right = -1, top = height, bottom = -1
        for y in 0..<height {
            for x in 0..<width where owners[y * width + x] == thing {
                left = min(left, x); right = max(right, x); top = min(top, y); bottom = max(bottom, y)
            }
        }
        return right < 0 ? nil : (left...right, top...bottom)
    }

    /// The pixel is on the edge of its own thing.
    func isEdge(x: Int, y: Int) -> Bool {
        let owner = owners[y * width + x]
        return x == 0 || y == 0 || x == width - 1 || y == height - 1
            || owners[y * width + x - 1] != owner || owners[y * width + x + 1] != owner
            || owners[(y - 1) * width + x] != owner || owners[(y + 1) * width + x] != owner
    }
}

/// Colour arithmetic on 0xRRGGBB pixels, and numbers that look random but are the same every time.
nonisolated enum Pixel {
    @inline(__always)
    static func mix(_ a: UInt32, _ b: UInt32, _ share: Double) -> UInt32 {
        func channel(_ shift: UInt32) -> UInt32 {
            let from = Double((a >> shift) & 255), to = Double((b >> shift) & 255)
            return UInt32(min(max(from + (to - from) * share + 0.5, 0), 255)) << shift
        }
        return channel(16) | channel(8) | channel(0)
    }

    static func ramp(_ stops: [UInt32], _ share: Double) -> UInt32 {
        let position = clamp(share, 0, 1) * Double(stops.count - 1)
        let index = min(stops.count - 2, Int(position))
        return mix(stops[index], stops[index + 1], position - Double(index))
    }

    @inline(__always)
    static func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double { max(low, min(high, value)) }

    /// 0 before `from`, 1 after `to`, and an S curve between them.
    @inline(__always)
    static func smooth(_ from: Double, _ to: Double, _ value: Double) -> Double {
        let share = clamp((value - from) / (to - from), 0, 1)
        return share * share * (3 - 2 * share)
    }

    /// 0..<1 from three whole numbers.
    @inline(__always)
    static func random(_ a: Int, _ b: Int = 0, _ c: Int = 0) -> Double {
        var hash = UInt32(truncatingIfNeeded: a) &* 374_761_393 &+ UInt32(truncatingIfNeeded: b) &* 668_265_263 &+ UInt32(truncatingIfNeeded: c) &* 1_440_662_683
        hash = (hash ^ hash >> 13) &* 1_274_126_177
        hash = (hash ^ hash >> 15) &* 1_103_515_245
        return Double(hash ^ hash >> 16) / 4_294_967_296
    }

    @inline(__always)
    static func noise(_ x: Double, _ y: Double, _ seed: Int) -> Double {
        let column = x.rounded(.down), row = y.rounded(.down)
        var u = x - column, v = y - row
        u = u * u * (3 - 2 * u)
        v = v * v * (3 - 2 * v)
        let i = Int(column), j = Int(row)
        let a = random(i, j, seed), b = random(i + 1, j, seed), c = random(i, j + 1, seed), d = random(i + 1, j + 1, seed)
        return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v
    }

    /// Three layers of noise: large shapes with smaller ones on them.
    @inline(__always)
    static func clouds(_ x: Double, _ y: Double, _ seed: Int) -> Double {
        noise(x, y, seed) * 0.56 + noise(x * 2.1, y * 2.1, seed + 11) * 0.29 + noise(x * 4.3, y * 4.3, seed + 23) * 0.15
    }

    static func seed(_ text: String) -> Int {
        Int(text.unicodeScalars.reduce(UInt32(7)) { $0 &* 31 &+ $1.value } & 0xFFFFFF)
    }
}

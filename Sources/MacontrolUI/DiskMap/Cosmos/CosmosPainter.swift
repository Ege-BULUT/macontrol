import CoreGraphics
import Foundation
import MacontrolCore

/// Draws a folder as a place. What a thing looks like from outside is the same drawing as its inside, only smaller, so
/// going in shows what was clicked. The scenes are in the other files of this folder; here are the pens they draw with
/// and the places they give to a folder's things.
nonisolated final class CosmosPainter {
    typealias Color = UInt32
    static let mostThings = 12

    let tree: ScanTree
    let width: Int
    let height: Int
    /// The width of a letter and the height of a line of text, in pixels.
    let letter: Int
    let line: Int
    let start: CosmosScale

    let colors: UnsafeMutableBufferPointer<Color>
    let owners: UnsafeMutableBufferPointer<Int16>
    let backdrop: UnsafeMutableBufferPointer<Bool>
    var tags: [CosmosPicture.Tag] = []
    var doors: [CosmosPicture.Door] = []

    private var thingsMemo: [Int: [CosmosThing]] = [:]
    private var circlesMemo: [Place: [Circle]] = [:]
    private var rectsMemo: [Place: [CGRect]] = [:]
    var worlds: [[Int]: CosmosWorld] = [:]
    var streets: [Int: [Plot]] = [:]
    private var floorsMemo: [Int: [Double]] = [:]

    /// The scenes and the thumbnails that ask where a folder's things are.
    enum Arrangement { case universe, galaxy, system, country, town, floors, rooms }
    private struct Place: Hashable { let arrangement: Arrangement, node: Int }
    struct Circle { var x, y, radius: Double }
    /// Where a building stands on its street.
    struct Plot { var x, width, height: Int }

    init(tree: ScanTree, width: Int, height: Int, letter: Int, line: Int) {
        self.tree = tree
        (self.width, self.height, self.letter, self.line) = (width, height, letter, line)
        start = CosmosScale.start(of: tree)
        colors = .allocate(capacity: width * height)
        owners = .allocate(capacity: width * height)
        backdrop = .allocate(capacity: width * height)
        colors.initialize(repeating: 0)
        owners.initialize(repeating: -1)
        backdrop.initialize(repeating: true)
    }

    deinit {
        colors.deallocate()
        owners.deallocate()
        backdrop.deallocate()
    }

    /// One picture per painter.
    static func picture(of node: Int, in tree: ScanTree, width: Int, height: Int, letter: Int, line: Int) -> CosmosPicture {
        let painter = CosmosPainter(tree: tree, width: max(width, 16), height: max(height, 16), letter: letter, line: line)
        let scale = painter.start.closer(by: painter.depth(of: node))
        painter.draw(node, at: scale)
        return CosmosPicture(
            width: painter.width, height: painter.height, scale: scale, start: painter.start, things: painter.things(in: node),
            colors: Array(painter.colors), owners: Array(painter.owners), backdrop: Array(painter.backdrop), tags: painter.tags, doors: painter.doors
        )
    }

    private func draw(_ node: Int, at scale: CosmosScale) {
        guard !things(in: node).isEmpty else { return drawSpace(seed: 3, 0x1a2a52, 0x4a2440) }
        switch scale {
        case .universe: drawUniverse(node)
        case .galaxy: drawGalaxy(node)
        case .starSystem: drawSystem(node)
        case .planet: drawPlanet(node)
        case .continent: drawContinent(node)
        case .country: drawCountry(node)
        case .city: drawCity(node)
        case .neighbourhood: drawNeighbourhood(node)
        case .building: drawBuilding(node)
        case .floor, .flat, .room: drawInside(node, scale)
        }
    }

    // MARK: Pens

    func mix(_ a: Color, _ b: Color, _ share: Double) -> Color { Pixel.mix(a, b, share) }
    func random(_ a: Int, _ b: Int = 0, _ c: Int = 0) -> Double { Pixel.random(a, b, c) }
    func clouds(_ x: Double, _ y: Double, _ seed: Int) -> Double { Pixel.clouds(x, y, seed) }
    func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double { Pixel.clamp(value, low, high) }
    /// Halves go up, also below zero.
    func whole(_ value: Double) -> Int { Int((value + 0.5).rounded(.down)) }
    func floor(_ value: Double) -> Int { Int(value.rounded(.down)) }

    func dot(_ x: Int, _ y: Int, _ color: Color, _ owner: Int? = nil) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        let index = y * width + x
        colors[index] = color
        backdrop[index] = false
        if let owner { owners[index] = Int16(owner) }
    }

    func dot(_ x: Double, _ y: Double, _ color: Color, _ owner: Int? = nil) { dot(whole(x), whole(y), color, owner) }

    func tint(_ x: Int, _ y: Int, _ color: Color, _ share: Double, _ owner: Int? = nil) {
        guard x >= 0, y >= 0, x < width, y < height, share > 0 else { return }
        let index = y * width + x
        colors[index] = Pixel.mix(colors[index], color, min(1, share))
        // A weak glow comes in with the sky, or it would be a dark ring around the light on the way in.
        if share > 0.45 { backdrop[index] = false }
        if let owner { owners[index] = Int16(owner) }
    }

    func tint(_ x: Double, _ y: Double, _ color: Color, _ share: Double, _ owner: Int? = nil) { tint(whole(x), whole(y), color, share, owner) }

    func fill(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ color: Color, _ owner: Int? = nil) {
        guard width > 0, height > 0 else { return }
        for row in y..<y + height { for column in x..<x + width { dot(column, row, color, owner) } }
    }

    func stroke(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ color: Color, _ share: Double = 1, dash: Int = 0) {
        let steps = max(1, whole(max(abs(x1 - x0), abs(y1 - y0))))
        for step in 0...steps where dash == 0 || step % (dash * 2) < dash {
            let way = Double(step) / Double(steps)
            tint(x0 + (x1 - x0) * way, y0 + (y1 - y0) * way, color, share)
        }
    }

    /// Every whole pixel position from `middle - reach` to `middle + reach`, inside the picture.
    func span(_ middle: Double, _ reach: Double, _ limit: Int) -> Range<Int> {
        let low = max(0, floor(middle - reach)), high = min(limit - 1, floor(middle + reach))
        return low..<max(low, high + 1)
    }

    /// Makes a round place belong to a thing, so that it can be hit between its pixels.
    func claim(_ circle: Circle, _ owner: Int) {
        for y in span(circle.y, circle.radius, height) {
            for x in span(circle.x, circle.radius, width) {
                let dx = Double(x) - circle.x, dy = Double(y) - circle.y
                if dx * dx + dy * dy <= circle.radius * circle.radius { owners[y * width + x] = Int16(owner) }
            }
        }
    }

    func addDoor(_ thing: Int, _ x: Double, _ y: Double, _ innerX: Double, _ innerY: Double, _ scaleX: Double, _ scaleY: Double? = nil) {
        doors.append(.init(thing: thing, x: x, y: y, innerX: innerX, innerY: innerY, scaleX: scaleX, scaleY: scaleY ?? scaleX))
    }

    var middle: (x: Double, y: Double) { (Double(width) / 2, Double(height) / 2) }

    // MARK: What a folder holds

    func depth(of node: Int) -> Int { tree.path(to: node).count - 1 }
    func seed(of node: Int) -> Int { Pixel.seed(tree.name(of: node) + String(depth(of: node))) }
    func parent(of node: Int) -> Int { tree.parent(of: node) ?? node }

    /// A folder's biggest things, and one more for all the small ones.
    func things(in node: Int) -> [CosmosThing] {
        if let known = thingsMemo[node] { return known }
        guard node == ScanTree.root || tree.isExpandable(node) else { return [] }
        let children = tree.children(of: node).map { (node: $0, bytes: tree.allocatedSize(of: $0)) }.sorted { ($1.bytes, $0.node) < ($0.bytes, $1.node) }
        let total = max(Double(tree.allocatedSize(of: node)), 1), depth = depth(of: node) + 1
        var count = min(children.firstIndex { $0.bytes == 0 } ?? children.count, Self.mostThings)
        while count > 1, Double(children[count - 1].bytes) / total < 0.0008 { count -= 1 }
        var things = children[..<count].map { child in
            let name = tree.name(of: child.node)
            return CosmosThing(item: .node(child.node), name: name, bytes: child.bytes, isFolder: tree.isExpandable(child.node), seed: Pixel.seed(name + String(depth)))
        }
        let rest = children[count...], bytes = rest.reduce(0) { $0 + $1.bytes }
        if bytes > 0 {
            things.append(CosmosThing(
                item: .smallerItems(parent: node, members: rest.map(\.node)), name: DiskMapText.smallerItems(rest.count), bytes: bytes, isFolder: false, seed: 7
            ))
        }
        thingsMemo[node] = things
        return things
    }

    /// Which of its parent's things a folder is. One of the small ones stands where they do.
    func index(of node: Int, in parent: Int) -> Int {
        let things = things(in: parent)
        return things.firstIndex { $0.node == node } ?? max(0, things.count - 1)
    }

    // MARK: Places for them

    func circles(_ arrangement: Arrangement, _ node: Int, _ make: () -> [Circle]) -> [Circle] {
        if let known = circlesMemo[Place(arrangement: arrangement, node: node)] { return known }
        let made = make()
        circlesMemo[Place(arrangement: arrangement, node: node)] = made
        return made
    }

    func rects(_ arrangement: Arrangement, _ node: Int, _ make: () -> [CGRect]) -> [CGRect] {
        if let known = rectsMemo[Place(arrangement: arrangement, node: node)] { return known }
        let made = make()
        rectsMemo[Place(arrangement: arrangement, node: node)] = made
        return made
    }

    func floors(_ node: Int, _ make: () -> [Double]) -> [Double] {
        if let known = floorsMemo[node] { return known }
        let made = make()
        floorsMemo[node] = made
        return made
    }

    var frame: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }

    /// Circles as big as their share, each with room for a name below it. The biggest goes first, near the middle; the
    /// rest find room around it. `hole` keeps the middle free for a sun, `most` is the largest radius.
    func pack(_ things: [CosmosThing], in box: CGRect, hole: Double = 0, most: Double = 0.42, fits: ((Double, Double, Double) -> Bool)? = nil) -> [Circle] {
        guard let first = things.first else { return [] }
        let count = things.count, letters = Double(line * 2), biggest = Double(first.bytes)
        let left = Double(box.minX), top = Double(box.minY), right = Double(box.maxX), bottom = Double(box.maxY), across = Double(box.width), down = Double(box.height)
        let centerX = left + across / 2, centerY = top + down / 2
        let names = things.map { Double(max(8, min($0.name.utf16.count, 16)) * letter) / 2 + 1 }
        let startX = left + across * (hole > 0 || count == 1 ? 0.5 : 0.38), startY = top + (down - letters) * 0.48
        // Sunflower order: from the middle outwards, all around.
        let spots = (0..<520).map { step in
            let angle = Double(step) * 2.39996 + Double(count + first.seed % 7), way = (Double(step) / 520).squareRoot()
            return (x: startX + cos(angle) * way * across * 0.62, y: startY + sin(angle) * way * (down - letters) * 0.58)
        }
        var size = min(across * 0.8, down) * most
        while size > 1.4 {
            var placed: [Circle] = []
            for index in 0..<count {
                let radius = max(2.4, size * (Double(things[index].bytes) / biggest).squareRoot()), name = names[index]
                let half = max(radius, min(name, across / 2 - 1))
                let spot = spots.first { spot in
                    let (x, y) = spot
                    if x - half < left + 1 || x + half > right - 1 || y - radius < top + 1 || y + radius + letters > bottom { return false }
                    if let fits, !fits(x, y, radius) { return false }
                    if hole > 0 {
                        let dx = x - centerX, dy = y - centerY
                        if dx * dx + dy * dy < (radius + hole) * (radius + hole) { return false }
                        if abs(dx) < name + hole, y + radius < centerY + hole, y + radius + letters > centerY - hole { return false }
                    }
                    let label = y + radius
                    return !placed.indices.contains { other in
                        let circle = placed[other], dx = abs(x - circle.x), dy = y - circle.y, otherLabel = circle.y + circle.radius
                        return dx * dx + dy * dy < (radius + circle.radius + 1.6) * (radius + circle.radius + 1.6)
                            || dx < name + names[other] && abs(label - otherLabel) < letters
                            || dx < name + circle.radius && label < otherLabel && label + letters > circle.y - circle.radius
                            || dx < names[other] + radius && otherLabel < label && otherLabel + letters > y - radius
                    }
                }
                guard let spot else { break }
                placed.append(Circle(x: spot.x, y: spot.y, radius: radius))
            }
            if placed.count == count { return placed }
            size *= 0.93
        }
        if fits != nil { return pack(things, in: box, hole: hole, most: most) }
        let rows = (count + 3) / 4
        return (0..<count).map { Circle(x: left + across * (Double($0 % 4) + 0.5) / 4, y: top + down * (Double($0 / 4) + 0.5) / Double(rows), radius: 2.4) }
    }

    /// Squarified rectangles in the order given, which need not be by size.
    func areas(_ values: [Double], in box: CGRect) -> [CGRect] {
        let order = values.indices.sorted { (values[$1], $0) < (values[$0], $1) }
        var result = [CGRect](repeating: .zero, count: values.count)
        for (index, rect) in zip(order, Squarify.rects(for: order.map { values[$0] }, in: box)) { result[index] = rect }
        return result
    }
}

import CoreGraphics
import Foundation

/// Building, floor, flat and room: a doll's house cut open, where every box holds the boxes inside it.
nonisolated extension CosmosPainter {
    /// Both ends included.
    struct Box {
        var x0, y0, x1, y1: Int
        /// It stands on a shelf, not on the floor of the room.
        var isOnShelf = false
        var width: Int { x1 - x0 + 1 }
        var height: Int { y1 - y0 + 1 }
    }

    private static let slabs: [Color] = [0xd9d0bd, 0xb5ac9a, 0x8f8778, 0x6f6a62]
    private static let books: [Color] = [0xc9564a, 0x4f8ab0, 0xd9b45a, 0x6aa070, 0xe4dccb]
    private static let paintings: [Color] = [0x5c93b8, 0x7fa86a, 0xb86a5c]

    /// The cut-open building; the names of its floors stand to the right of it.
    var shell: (x: Int, width: Int, height: Int, ground: Int) {
        let names = min(Double(24 * letter), Double(width) * 0.3), across = floor(min(Double(width) - names - 8, Double(height) * 1.8))
        return (max(3, floor((Double(width) - names - Double(across)) / 2)), across, height - 12, height - 3)
    }

    private var full: Box { Box(x0: 3, y0: 3, x1: width - 3, y1: height - 3) }

    /// How the height of a building is shared by its floors, each high enough for a line of text. The front and the
    /// inside both use it.
    func floorShares(_ node: Int) -> [Double] {
        floors(node) {
            let things = things(in: node), total = things.reduce(0) { $0 + Double($1.bytes) }
            guard !things.isEmpty else { return [] }
            let least = min(0.9 / Double(things.count), Double(line + 2) / (Double(height) * 0.8)), shares = things.map { max(least, Double($0.bytes) / total) }
            let excess = shares.reduce(0, +) - 1, room = shares.reduce(0) { $0 + max(0, $1 - least) }
            return shares.map { $0 - excess * max(0, $0 - least) / (room > 0 ? room : 1) }
        }
    }

    /// The places of a folder's things in a box, as shares of it: floors on top of each other, a few flats side by side,
    /// more of them in a patchwork.
    private func places(_ node: Int, _ scale: CosmosScale) -> [CGRect] {
        guard scale != .building else {
            return rects(.floors, node) {
                var y = 1.0
                return floorShares(node).map { share in
                    y -= share
                    return CGRect(x: 0, y: y, width: 1, height: share)
                }
            }
        }
        return rects(.rooms, node) {
            let things = things(in: node), total = things.reduce(0) { $0 + Double($1.bytes) }, least = things.count <= 2 ? 0.16 : 0.03
            let shares = things.map { max(least, Double($0.bytes) / total) }, sum = shares.reduce(0, +)
            guard things.count <= 2 else {
                return areas(shares, in: CGRect(x: 0, y: 0, width: 2, height: 1)).map { CGRect(x: $0.minX / 2, y: $0.minY, width: $0.width / 2, height: $0.height) }
            }
            var x = 0.0
            return shares.map { share in
                defer { x += share / sum }
                return CGRect(x: x, y: 0, width: share / sum, height: 1)
            }
        }
    }

    private func box(_ rect: CGRect, in box: Box) -> Box {
        let x0 = whole(Double(box.x0) + rect.minX * Double(box.width)), y0 = whole(Double(box.y0) + rect.minY * Double(box.height))
        return Box(
            x0: x0, y0: y0, x1: max(x0, whole(Double(box.x0) + (rect.minX + rect.width) * Double(box.width)) - 2),
            y1: max(y0, whole(Double(box.y0) + (rect.minY + rect.height) * Double(box.height)) - 2), isOnShelf: rect.minY + rect.height < 0.99
        )
    }

    private func addDoor(_ thing: Int, from box: Box, to inner: Box) {
        addDoor(
            thing, Double(box.x0 + box.x1 + 1) / 2, Double(box.y0 + box.y1 + 1) / 2, Double(inner.x0 + inner.x1 + 1) / 2, Double(inner.y0 + inner.y1 + 1) / 2,
            Double(box.width) / Double(inner.width), Double(box.height) / Double(inner.height)
        )
    }

    // MARK: Scenes

    func drawBuilding(_ node: Int) {
        let shell = shell, seed = seed(of: node), color = wall(seed), things = things(in: node), right = shell.x + shell.width - 1, ground = shell.ground, shaft = 5
        drawDusk(ground: ground, seed: self.seed(of: parent(of: node)), hasMoon: false)
        let roof = ground - shell.height
        fill(shell.x - 1, roof, shell.width + 2, shell.height, mix(color, 0x050a14, 0.25))
        fill(shell.x - 2, roof - 1, shell.width + 4, 2, mix(color, 0xffffff, 0.2))
        for x in stride(from: shell.x + 3, to: shell.x + (shell.width + 1) / 2, by: 5) { drawTree(x, roof - 1, seed: seed) }
        drawHouse(shell.x + floor(Double(shell.width) * 0.62), max(5, floor(Double(shell.width) * 0.16)), roof - 1, 4, seed: seed, owner: nil, wall: color)
        fill(shell.x, roof + 1, shaft, shell.height - 1, 0x161b28)
        for y in stride(from: roof + 1, to: ground, by: 2) { dot(shell.x + 2, y, 0x39445c) }

        let inside = Box(x0: shell.x + shaft + 1, y0: roof + 1, x1: right, y1: ground)
        for (index, place) in places(node, .building).enumerated() {
            let box = box(place, in: inside), high = box.height, hasTwoLines = high >= line * 2
            fill(shell.x, box.y1 + 1, shell.width, 1, mix(color, 0xffffff, 0.32), index)
            fill(shell.x, box.y0, shaft, high, 0x161b28, index)
            drawHome(box, things[index], .building, owner: index, depth: 0)
            tags.append(.init(
                thing: index, x: Double(right + 4), y: Double(box.y0) + Double(high) / 2 - Double(hasTwoLines ? line : line / 2), width: Double(width - right - 5),
                isOneLine: !hasTwoLines, tick: Double(right + 2)
            ))
            if things[index].isFolder { addDoor(index, from: box, to: full) }
        }
        fill(shell.x + shell.width / 2 - 2, ground - 1, 5, 1, 0xffd98a)
        drawTree(1, ground, seed: seed)
        drawLamp(min(width - 3, right + 6), ground)
    }

    func drawInside(_ node: Int, _ scale: CosmosScale) {
        let things = things(in: node), slab = Self.slabs[0]
        if scale == .room {
            furnish(Box(x0: 1, y0: 1, x1: width - 2, y1: height - 2), seed: seed(of: node), owner: nil, .nothing)
            fill(0, 0, width, 1, slab)
            fill(0, 0, 1, height, slab)
            fill(width - 1, 0, 1, height, slab)
            fill(0, height - 2, width, 2, 0x5e4230)
        } else {
            fill(0, 0, width, height, slab)
        }
        backdrop.update(repeating: false)
        for (index, place) in places(node, scale).enumerated() {
            let box = box(place, in: full)
            drawHome(box, things[index], scale, owner: index, depth: 0)
            if scale == .room { for y in box.y0...box.y1 { for x in box.x0...box.x1 where x < width && y < height { owners[y * width + x] = Int16(index) } } }
            tags.append(.init(
                thing: index, x: Double(box.x0 + 1), y: Double(box.y0 + 1), width: Double(box.x1 - box.x0 - 1), isOnThing: true, height: Double(box.height), hasPlate: true
            ))
            if things[index].isFolder { addDoor(index, from: box, to: full) }
        }
    }

    // MARK: What is in the boxes

    /// One thing in its box: a file is a furnished room, a folder is cut open again as long as there is space.
    private func drawHome(_ box: Box, _ thing: CosmosThing, _ scale: CosmosScale, owner: Int, depth: Int) {
        guard box.width >= 1, box.height >= 1 else { return }
        if scale == .room { return drawCrate(box, thing, owner) }
        let inner = thing.node.map { thing.isFolder ? things(in: $0) : [] } ?? []
        guard let node = thing.node, !inner.isEmpty, box.width >= 12, box.height >= 6, depth <= 2 else {
            return furnish(box, seed: thing.seed, owner: owner, thing.isFolder ? .home : .collection(Kind(thing.name)))
        }
        let next = scale.closer(by: 1)
        if scale == .flat { furnish(box, seed: thing.seed, owner: owner, .nothing) } else { fill(box.x0, box.y0, box.width, box.height, Self.slabs[min(3, depth + 1)], owner) }
        for (place, thing) in zip(places(node, next), inner) { drawHome(self.box(place, in: box), thing, next, owner: owner, depth: depth + 1) }
    }

    /// A folder in a room is a chest, a file is a parcel. It is as big as it can be and stands on the floor or a shelf.
    private func drawCrate(_ box: Box, _ thing: CosmosThing, _ owner: Int) {
        let across = max(1, whole(Double(box.width) * 0.86)), up = max(1, whole(min(Double(box.height) * 0.8, Double(across) * 0.75)))
        let x = box.x0 + (box.width - across) >> 1, y = box.y1 - up + 1
        let color: Color = thing.isFolder ? [0x8c5a3c, 0x6d7d4c, 0x4c6a8c, 0x8a4f5a][thing.seed % 4] : [0xb8925e, 0xa9814f, 0xc7a66f][thing.seed % 3]
        if box.isOnShelf { fill(box.x0 - 1, box.y1 + 1, box.width + 2, 1, 0x8a5f3f, owner) }
        fill(x, y, across, up, color, owner)
        if up > 2 {
            fill(x, y, across, 1, mix(color, 0xffffff, 0.3), owner)
            if across > 3 { fill(x + across - 1, y, 1, up, mix(color, 0, 0.35), owner) }
        }
        guard up > 3, across > 4 else { return }
        if thing.isFolder {
            let lid = y + floor(Double(up) * 0.36)
            fill(x, lid, across, 1, mix(color, 0, 0.45), owner)
            fill(x + across >> 1 - 1, lid, 2, 2, 0xe8c866, owner)
        } else {
            fill(x + floor(Double(across) * 0.44), y, max(1, floor(Double(across) * 0.12)), up, mix(color, 0xffffff, 0.35), owner)
        }
    }

    private enum Furniture { case nothing, home, collection(Kind) }

    /// A room seen from the side: wall, lamp, pictures, and furniture for what is in it.
    private func furnish(_ box: Box, seed: Int, owner: Int?, _ furniture: Furniture) {
        guard box.width >= 3, box.height >= 3 else { return fill(box.x0, box.y0, box.width, box.height, 0x8a6f52, owner) }
        let center = Double(box.x0 + box.x1 + 1) / 2, wall: Color = [0x6b5a4a, 0x4f6472, 0x5d6a52, 0x70555c, 0x5a5878, 0x7a6a50][seed % 6]
        let lit = mix(wall, 0xffdf9a, 0.3), dark = mix(wall, 0x0a0d16, 0.45), reach = max(Double(box.width) * 0.62, Double(box.height))
        for y in box.y0...box.y1 {
            for x in box.x0...box.x1 { dot(x, y, mix(lit, dark, clamp(hypot(Double(x) + 0.5 - center, Double(y - box.y0) * 1.25) / reach, 0, 1)), owner) }
        }
        // Everything is built from squares of this size, so it grows with the room.
        let unit = max(1, whole(min(Double(box.height) / 17, Double(box.width) / 15))), across = box.width / unit, up = box.height / unit
        let left = box.x0 + (box.width - across * unit) >> 1, top = box.y1 + 1 - up * unit, ground = up - 1
        func put(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ color: Color) { fill(left + x * unit, top + y * unit, width * unit, height * unit, color, owner) }

        fill(floor(center), box.y0, max(1, unit >> 1), unit * 2, 0x2a2a30, owner)
        fill(floor(center) - unit + unit >> 1, box.y0 + unit, unit * 2 - 1, unit, 0xfff0c0, owner)
        if up < 6 { return }
        if case .nothing = furniture { return }
        if up > 10, across > 14 {
            var x = 4
            while x + 6 < across - 2 {
                let chance = random(seed, x, 7)
                if abs(x + 2 - across >> 1) >= 4 {
                    if chance < 0.5 {
                        put(x, 3, 6, 5, 0xe8dcc0)
                        put(x + 1, 4, 4, 3, 0x1a2c4c)
                        put(x + 3, 4, 1, 3, 0xe8dcc0)
                        put(x + 1 + floor(chance * 6), 4, 1, 1, 0xffeebd)
                    } else if chance < 0.8 {
                        put(x, 4, 4, 3, 0xd9c48e)
                        put(x + 1, 5, 2, 1, Self.paintings[x % 3])
                    }
                }
                x += 11 + floor(random(seed, x, 2) * 9)
            }
        }
        // One piece beside the other until the room is full. A piece that doesn't fit is skipped.
        var x = 1, count = 0
        func place(_ width: Int, _ draw: (Int) -> Void) {
            guard x + width <= across - 1 else { return }
            draw(x)
            x += width + 1 + floor(random(seed, x) * 3)
        }
        func shelf(_ x: Int, _ high: Int) {
            put(x, ground - high + 1, 4, high, 0x5a3f2c)
            for y in stride(from: ground - high + 2, through: ground, by: 2) { for b in 0..<4 { put(x + b, y, 1, 1, Self.books[floor(random(x + b, y, seed) * 5)]) } }
        }
        if case .collection(let kind) = furniture, kind != .other {
            while x + 3 < across, count < 60 {
                count += 1
                switch kind {
                case .video:
                    place(4) {
                        put($0, ground - 1, 4, 2, 0x6e2f38)
                        put($0, ground - 3, 1, 2, 0x8a3f49)
                    }
                case .image:
                    place(7) {
                        let high = min(5, up - 5)
                        put($0, ground - high - 1, 6, high, 0xd9c48e)
                        put($0 + 1, ground - high, 4, max(1, high - 2), Self.paintings[count % 3])
                        put($0 + 1, ground - 1, 1, 2, 0x6a4a34)
                        put($0 + 4, ground - 1, 1, 2, 0x6a4a34)
                    }
                case .audio:
                    place(5) {
                        put($0, ground - 4, 4, 5, 0x2b2430)
                        put($0 + 1, ground - 3, 2, 1, 0x9a86c0)
                        put($0 + 1, ground - 1, 2, 1, 0x9a86c0)
                    }
                case .text: place(4) { shelf($0, min(up - 3, 8)) }
                case .archive, .data, .code, .other:
                    let high = 2 + floor(random(seed, count) * Double(min(up - 4, 9)))
                    place(4) {
                        let isArchive = kind == .archive
                        put($0, ground - high + 1, 4, high, (isArchive ? [0xa9814f, 0x8f6b40, 0xb8925e] : [0x36424f, 0x2c3743, 0x414e5c])[count % 3])
                        if isArchive { put($0 + 1, ground - high + 1, 1, high, 0xd9bd8c) }
                        else { for y in stride(from: 0, to: high, by: 2) { put($0 + 1 + (count + y) % 2, ground - y, 1, 1, y % 4 != 0 ? 0x6fe0a0 : 0x7fc8ff) } }
                    }
                }
            }
            return
        }
        while x + 2 < across, count < 20 {
            count += 1
            switch floor(random(seed, count, 5) * 7) {
            case 0:
                place(7) { // bed
                    put($0, ground - 1, 7, 2, 0x8c5a3c)
                    put($0, ground - 2, 7, 1, [0x7fa6c9, 0xb0707a, 0x9ab089][seed % 3])
                    put($0, ground - 3, 2, 1, 0xf0ece2)
                }
            case 1:
                place(6) { // sofa
                    let color: Color = [0x3f7a78, 0x9a5a48, 0x5a6a9a][seed % 3]
                    put($0, ground - 1, 6, 2, color)
                    put($0, ground - 3, 1, 2, mix(color, 0xffffff, 0.15))
                    put($0 + 5, ground - 3, 1, 2, mix(color, 0, 0.2))
                    put($0 + 1, ground - 2, 4, 1, mix(color, 0xffffff, 0.2))
                }
            case 2:
                place(5) { // table
                    put($0, ground - 2, 5, 1, 0xa9764c)
                    put($0, ground - 1, 1, 2, 0x7a5236)
                    put($0 + 4, ground - 1, 1, 2, 0x7a5236)
                    put($0 + 2, ground - 3, 1, 1, 0xff9f7a)
                }
            case 3: if up > 7 { place(4) { shelf($0, min(up - 3, 7)) } }
            case 4:
                place(2) { // plant
                    put($0, ground, 2, 1, 0xb0693f)
                    put($0, ground - 2, 2, 2, 0x4f9a5c)
                    put($0, ground - 3, 1, 1, 0x6ab872)
                }
            case 5:
                if up > 9 {
                    place(4) { // door
                        put($0, ground - 8, 4, 9, 0x3a2a20)
                        put($0 + 1, ground - 7, 2, 7, 0x6a4a34)
                        put($0 + 2, ground - 4, 1, 1, 0xe8c866)
                    }
                }
            default:
                place(4) { // television
                    put($0, ground - 1, 4, 2, 0x4a3b30)
                    put($0, ground - 4, 4, 3, 0x15181f)
                    put($0 + 1, ground - 3, 2, 1, 0x6fb8e8)
                }
            }
        }
    }
}

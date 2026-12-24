import CoreGraphics
import Foundation

/// One planet as a flat map: which piece of land belongs to which folder, down to the countries. The globe, the
/// continent and the country scenes all ask it, so a coast stays the same coast from orbit down to the beach.
nonisolated final class CosmosWorld {
    struct Look { let sea, shore: UInt32, land: [UInt32], air, dot: UInt32 }
    struct Ground {
        let land: Int
        /// -1 on land without countries.
        var country: Int
        /// How far inland, below 0 in the sea.
        let inland: Double
    }

    static let size = CGSize(width: 170, height: 100)
    private static let looks = [
        Look(sea: 0x1c5684, shore: 0x3f92b8, land: [0x5f9d5a, 0x3f7f55, 0xc4a262, 0x8fa257, 0xa3b3a6, 0xb27350], air: 0x79c0ff, dot: 0x6fb0d8),
        Look(sea: 0x1d6b66, shore: 0x4bb09a, land: [0x86a24c, 0x4d8a4a, 0xd0b366, 0x6f9a5a, 0xb4bd8a, 0x9a7a4a], air: 0x86f0d0, dot: 0x63c9a8),
        Look(sea: 0x5a2f28, shore: 0x8f4f3a, land: [0xc98a58, 0xb5714e, 0xd9a870, 0xa3604a, 0xcfa184, 0x8f5a48], air: 0xffb08a, dot: 0xd98a62),
        Look(sea: 0x3a6f9a, shore: 0x7fb8d8, land: [0xdfeaf0, 0xc2d6e2, 0xa9c2cf, 0xe9f0f2, 0x93aebd, 0xb9cdd0], air: 0xd6f0ff, dot: 0xc4e2f0),
        Look(sea: 0x2a2f5c, shore: 0x5a62a8, land: [0x7f8a5a, 0x5f7a68, 0xa8926a, 0x8a7a6a, 0x6a8a7a, 0xb09a7a], air: 0xa8b4ff, dot: 0x9aa4d8),
    ]
    static func look(_ seed: Int) -> Look { looks[[0, 1, 2, 0, 3, 4, 0][seed % 7]] }

    let seed: Int
    let look: Look
    let lands: [CGRect]
    /// Per land; empty for a file.
    let countries: [[CGRect]]

    init(seed: Int, lands: [CGRect], countries: [[CGRect]]) {
        (self.seed, self.lands, self.countries) = (seed, lands, countries)
        look = Self.look(seed)
    }

    /// Zooming in (`detail` 1 and 2) only adds smaller bends.
    func ground(_ x: Double, _ y: Double, detail: Int) -> Ground? {
        var dx = (Pixel.clouds(x / 17, y / 17, seed) - 0.5) * 19, dy = (Pixel.clouds(x / 17 + 40, y / 17, seed + 3) - 0.5) * 17
        if detail > 0 {
            dx += (Pixel.clouds(x / 2.7, y / 2.7, seed + 5) - 0.5) * 2.3
            dy += (Pixel.clouds(x / 2.7 + 9, y / 2.7, seed + 6) - 0.5) * 2.3
        }
        if detail > 1 {
            dx += (Pixel.clouds(x / 0.6, y / 0.6, seed + 8) - 0.5) * 0.5
            dy += (Pixel.clouds(x / 0.6 + 9, y / 0.6, seed + 9) - 0.5) * 0.5
        }
        let px = Pixel.clamp(x + dx, 0.001, Self.size.width - 0.001), py = Pixel.clamp(y + dy, 0.001, Self.size.height - 0.001)
        guard let land = lands.firstIndex(where: { $0.contains(CGPoint(x: px, y: py)) }) else { return nil }
        let rect = lands[land], left = Double(rect.minX), top = Double(rect.minY), across = Double(rect.width), down = Double(rect.height), short = min(across, down)
        // A rounded box with a ragged edge.
        let u = abs(x + dx - left - across / 2) / (across / 2), v = abs(y + dy - top - down / 2) / (down / 2)
        let ragged = 0.035 + 0.42 * max(0, Pixel.clouds(x * 3.4 / short + Double(seed % 50), y * 3.4 / short, seed + 8) - 0.44)
        let inland = (1 - (u * u * u * u + v * v * v * v).squareRoot().squareRoot()) * short / 2 - short * ragged
        var ground = Ground(land: land, country: -1, inland: inland)
        if inland > 0, !countries[land].isEmpty {
            let bend = short / 9 * 1.6
            let point = CGPoint(
                x: Pixel.clamp(px + (Pixel.clouds(x / 3.6, y / 3.6, seed + 21) - 0.5) * bend, left + 0.001, left + across - 0.001),
                y: Pixel.clamp(py + (Pixel.clouds(x / 3.6 + 7, y / 3.6, seed + 22) - 0.5) * bend, top + 0.001, top + down - 0.001)
            )
            ground.country = countries[land].firstIndex { $0.contains(point) } ?? -1
        }
        return ground
    }

    func climate(land: Int, country: Int) -> UInt32 {
        let color = look.land[(seed + land) % 6]
        return country < 0 ? color : Pixel.mix(color, look.land[(seed + land + country * 2 + 1) % 6], 0.55)
    }

    func color(_ x: Double, _ y: Double, _ ground: Ground?, detail: Int) -> UInt32 {
        let isClose = detail > 0
        guard let ground, ground.inland > 0 else {
            return Pixel.mix(look.shore, look.sea, Pixel.clamp((ground.map { -$0.inland } ?? 3) * (isClose ? 1.5 : 0.8), 0, 1))
        }
        let base = climate(land: ground.land, country: ground.country)
        let hills = Pixel.clouds(x / 8, y / 8, seed + ground.land * 9), bushes = isClose ? Pixel.clouds(x / 1.5, y / 1.5, seed + 4) : 0.5
        var color = Pixel.mix(base, Pixel.mix(base, 0x1f3a2c, 0.55), Pixel.clamp((0.56 - hills) * 2.4 + (0.5 - bushes) * 1.2, 0, 0.8))
        if hills > 0.6 { color = Pixel.mix(color, 0xa39a8a, Pixel.clamp((hills - 0.6) * 5, 0, 0.75)) }
        if hills > 0.69 { color = Pixel.mix(color, 0xf0f4f5, Pixel.clamp((hills - 0.69) * 18, 0, 0.9)) }
        if isClose, bushes < 0.24 { color = Pixel.mix(look.shore, look.sea, 0.3) }
        if ground.inland < (isClose ? 0.35 : 1) { color = Pixel.mix(color, 0xead9a4, 0.5) }
        return color
    }
}

/// Planet, continent and country.
nonisolated extension CosmosPainter {
    typealias World = CosmosWorld

    /// A part of a world's map, fitted to the picture.
    private struct Window {
        let scale, x, y: Double
        init(_ rect: CGRect, _ painter: CosmosPainter, near: Double = 1) {
            scale = near * min(Double(painter.width) * 0.84 / rect.width, Double(painter.height) * 0.86 / rect.height)
            (x, y) = (rect.midX, rect.midY)
        }
    }

    private static var near: Double { 1.35 }
    /// How much wider than its circle on the map a town is.
    private static var townReach: Double { 2.3 }

    var globeRadius: Double { min(Double(height) * 0.475, Double(width) * 0.36) }

    /// Land for each thing by its share, but never so little that it can't be seen.
    private func shares(_ things: [CosmosThing]) -> [Double] {
        let bytes = things.map { Double($0.bytes) }, least = bytes.reduce(0, +) * min(0.06, 0.5 / Double(max(things.count, 1)))
        return bytes.map { max($0, least) }
    }

    /// `visited` takes the place of the small things' land when it is one of them.
    private func world(of node: Int, visiting visited: Int? = nil) -> World {
        let key = [node, visited ?? -1]
        if let known = worlds[key] { return known }
        let things = things(in: node), lands = areas(shares(things), in: CGRect(origin: .zero, size: World.size))
        let stranger = visited.flatMap { visited in things.contains { $0.node == visited } ? nil : index(of: visited, in: node) }
        let countries = things.indices.map { land -> [CGRect] in
            guard let inner = land == stranger ? visited : things[land].isFolder ? things[land].node : nil else { return [] }
            return areas(shares(self.things(in: inner)), in: lands[land])
        }
        let world = World(seed: seed(of: node), lands: lands, countries: countries)
        worlds[key] = world
        return world
    }

    /// The flat map as a disc, and back.
    private func onDisc(_ point: CGPoint) -> (x: Double, y: Double) {
        let u = point.x / World.size.width * 2 - 1, v = point.y / World.size.height * 2 - 1
        return (u * (1 - v * v / 2).squareRoot(), v * (1 - u * u / 2).squareRoot())
    }

    func drawGlobe(_ x: Double, _ y: Double, _ radius: Double, _ node: Int, owner: Int?) {
        let world = world(of: node), root = 2 * 2.0.squareRoot(), isLarge = radius > 14, hasRing = random(world.seed, 5) < 0.3 && radius > 3
        func drawRing(inFront: Bool) {
            let steps = Int((radius * 20).rounded(.up))
            for step in 0..<steps {
                let angle = Double(step) / (radius * 20) * 6.283
                guard (sin(angle) > 0) == inFront, Double(step) < radius * 20 else { continue }
                for (reach, share) in [(1.24, 0.45), (1.33, 0.7), (1.42, 0.35)] {
                    tint(x + cos(angle) * radius * reach, y + sin(angle) * radius * reach * 0.2 + cos(angle) * radius * 0.16, 0xe3d2ab, share)
                }
            }
        }
        if hasRing { drawRing(inFront: false) }
        for row in span(y, radius + 3, height) {
            for column in span(x, radius + 3, width) {
                let nx = (Double(column) - x) / radius, ny = (Double(row) - y) / radius, square = nx * nx + ny * ny
                if square > 1 {
                    let away = (square.squareRoot() - 1) * radius, air = isLarge ? 3.4 : 1.2
                    if away < air { tint(column, row, world.look.air, 0.46 * (1 - away / air) * clamp(0.75 - nx * 0.7 - ny * 0.3, 0.1, 1)) }
                    continue
                }
                let a = nx * nx - ny * ny
                let u = 0.5 * max(0, 2 + a + root * nx).squareRoot() - 0.5 * max(0, 2 + a - root * nx).squareRoot()
                let v = 0.5 * max(0, 2 - a + root * ny).squareRoot() - 0.5 * max(0, 2 - a - root * ny).squareRoot()
                let mapX = (u + 1) * World.size.width / 2, mapY = (v + 1) * World.size.height / 2
                let ground = world.ground(mapX, mapY, detail: 0)
                var color = world.color(mapX, mapY, ground, detail: 0)
                if abs(v) > 0.93 { color = mix(color, 0xeef4f6, 0.8) }
                let cloud = clouds(mapX / 17 + Double(world.seed % 9), mapY / 7, world.seed + 31)
                if cloud > 0.64 { color = mix(color, 0xf8fbfc, clamp((cloud - 0.64) * 5, 0, 0.42)) }
                let light = clamp(0.26 + (-nx * 0.6 - ny * 0.4 + (1 - square).squareRoot() * 0.62) * 0.86, 0.1, 1.1)
                color = light > 1 ? mix(color, 0xffffff, light - 1) : mix(0x04070f, color, light)
                let land = ground.flatMap { $0.inland > 0 ? $0.land : nil }
                tint(column, row, color, square > 0.95 ? 0.78 : 1, owner ?? land)
            }
        }
        if hasRing { drawRing(inFront: true) }
    }

    func drawPlanet(_ node: Int) {
        let radius = globeRadius, world = world(of: node), (centerX, centerY) = middle
        drawSpace(seed: seed(of: node), 0x162547, 0x2a2f52)
        drawGlobe(centerX, centerY, radius, node, owner: nil)
        for (index, thing) in things(in: node).enumerated() {
            let land = world.lands[index], place = onDisc(CGPoint(x: land.midX, y: land.midY)), x = centerX + place.x * radius, y = centerY + place.y * radius
            if thing.isFolder, let continent = thing.node {
                for (country, rect) in zip(things(in: continent), world.countries[index]) where country.isFolder {
                    let light = onDisc(CGPoint(x: rect.midX, y: rect.midY)), lx = centerX + light.x * radius, ly = centerY + light.y * radius
                    dot(lx, ly, 0xffe2a0, index)
                    tint(lx + 1, ly, 0xffd07a, 0.6)
                    tint(lx - 1, ly, 0xffd07a, 0.35)
                }
                let inner = Window(land, self).scale
                addDoor(index, x, y, centerX, centerY, radius * 2 / World.size.width * 0.86 / inner, min(0.9, radius * 2 / World.size.height * 0.86 / inner))
            }
            tags.append(.init(
                thing: index, x: x, y: y - Double(line), width: land.width / World.size.width * 2 * radius * 0.8, isCentered: true, isOnThing: true,
                height: land.height / World.size.height * 2 * radius * 0.8
            ))
        }
    }

    /// The land a continent stands on, and the piece of it a country has.
    private func land(of node: Int) -> CGRect { world(of: parent(of: node), visiting: node).lands[index(of: node, in: parent(of: node))] }
    private func country(of node: Int) -> CGRect {
        let continent = parent(of: node), planet = parent(of: continent)
        return world(of: planet, visiting: continent).countries[index(of: continent, in: planet)][index(of: node, in: continent)]
    }

    /// The towns of a country, all of them on its own ground.
    private func inCountry(_ node: Int) -> [Circle] {
        circles(.country, node) {
            let rect = country(of: node), window = Window(rect, self, near: Self.near), continent = parent(of: node), planet = parent(of: continent)
            let world = world(of: planet, visiting: continent), land = index(of: continent, in: planet), country = index(of: node, in: continent)
            let across = min(Double(width) - 4, rect.width * window.scale), down = min(Double(height) - 4, rect.height * window.scale)
            let box = CGRect(x: (Double(width) - across) / 2, y: (Double(height) - down) / 2, width: across, height: down)
            return pack(things(in: node), in: box, most: 0.36) { [self] x, y, radius in
                [-0.8, 0, 0.8].allSatisfy { side in
                    let ground = world.ground(window.x + (x + side * radius - middle.x) / window.scale, window.y + (y + radius * 0.4 - middle.y) / window.scale, detail: 1)
                    guard let ground else { return false }
                    return ground.inland >= 0.2 && ground.land == land && ground.country == country
                }
            }
        }
    }

    private enum Region { case far, own, thing(Int) }

    /// The map from above, with borders. Land that isn't part of the folder is dimmed.
    private func drawMap(_ world: World, _ window: Window, night: Double, region: (World.Ground) -> Region) {
        let detail = window.scale > 9 ? 2 : 1
        var borders = [Int](repeating: 0, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                let mapX = window.x + (Double(x) - middle.x) / window.scale, mapY = window.y + (Double(y) - middle.y) / window.scale
                let isOff = mapX < -9 || mapY < -9 || mapX >= World.size.width + 9 || mapY >= World.size.height + 9
                let ground = isOff ? nil : world.ground(mapX, mapY, detail: detail)
                var color = world.color(mapX, mapY, ground, detail: detail)
                let index = y * width + x, chance = random(x, y, 3)
                if let ground, ground.inland > 0 {
                    if chance < 0.07 { color = mix(color, 0x1c3524, 0.25) }
                    switch region(ground) {
                    case .far: color = mix(color, 0x0d1524, 0.45)
                    case .own: backdrop[index] = false
                    case .thing(let thing):
                        backdrop[index] = false
                        owners[index] = Int16(thing)
                    }
                    borders[index] = ground.land * 64 + ground.country + 2
                } else if chance < 0.02 {
                    color = mix(color, 0xcfe8f0, 0.35)
                }
                colors[index] = mix(color, 0x141b3a, night)
            }
        }
        for y in 0..<height - 1 {
            for x in 0..<width - 1 {
                let index = y * width + x, here = borders[index], right = borders[index + 1], below = borders[index + width]
                if here != 0, right != 0 && right != here || below != 0 && below != here { colors[index] = mix(colors[index], 0x1b140c, (x + y) % 4 < 3 ? 0.55 : 0.2) }
            }
        }
    }

    /// Mountains and trees, only where they have ground on all sides.
    private func drawPeaks(seed: Int, count: Int) {
        let mountain: [(Int, Int, Color)] = [
            (0, -2, 0xf2f5f6), (-1, -1, 0xa79f91), (0, -1, 0xc7c0b2), (1, -1, 0x6f685c), (-2, 0, 0x968e80), (-1, 0, 0xa79f91), (0, 0, 0x8b8375), (1, 0, 0x6f685c), (2, 0, 0x5c564b),
        ]
        let tree: [(Int, Int, Color)] = [(0, -1, 0x2c5f3e), (-1, 0, 0x2c5f3e), (0, 0, 0x2c5f3e), (1, 0, 0x2c5f3e)]
        for index in 0..<count {
            let x = whole(random(seed, index) * Double(width)), y = whole(random(seed, index, 9) * Double(height))
            guard x >= 3, y >= 3, x + 3 < width, y < height else { continue }
            let owner = owners[y * width + x]
            guard owner >= 0, owners[y * width + x - 3] == owner, owners[y * width + x + 3] == owner, owners[(y - 3) * width + x] == owner else { continue }
            for (dx, dy, color) in index % 2 == 1 ? mountain : tree { dot(x + dx, y + dy, index % 2 == 0 && dy == -1 ? 0x3d7d4f : color, Int(owner)) }
        }
    }

    func drawContinent(_ node: Int) {
        let planet = parent(of: node), world = world(of: planet, visiting: node), own = index(of: node, in: planet), window = Window(land(of: node), self)
        drawMap(world, window, night: 0.06) { $0.land != own ? .far : $0.country >= 0 ? .thing($0.country) : .far }
        drawPeaks(seed: seed(of: node), count: 90)
        for (index, thing) in things(in: node).enumerated() {
            let rect = world.countries[own][index]
            let x = middle.x + (rect.midX - window.x) * window.scale, y = middle.y + (rect.midY - window.y) * window.scale
            if thing.isFolder, let country = thing.node {
                let scale = window.scale / Window(rect, self, near: Self.near).scale
                for (town, place) in zip(things(in: country), inCountry(country)) {
                    let tx = x + (place.x - middle.x) * scale, ty = y + (place.y - middle.y) * scale
                    if town.isFolder, let inner = town.node {
                        drawTown(tx, ty, scale * place.radius * Self.townReach / Double(width), inner, owner: index)
                    } else {
                        drawHouse(alone: town, tx, ty, place.radius * scale, owner: index, most: Double(height) * 0.13 * scale)
                    }
                }
                addDoor(index, x, y, middle.x, middle.y, scale)
            }
            tags.append(.init(
                thing: index, x: x, y: y - rect.height * window.scale * 0.5 + 2, width: rect.width * window.scale * 0.8, isCentered: true, isOnThing: true,
                height: rect.height * window.scale
            ))
        }
    }

    func drawCountry(_ node: Int) {
        let continent = parent(of: node), planet = parent(of: continent), world = world(of: planet, visiting: continent)
        let land = index(of: continent, in: planet), own = index(of: node, in: continent)
        drawMap(world, Window(country(of: node), self, near: Self.near), night: 0.14) { $0.land == land && ($0.country == own || $0.country < 0) ? .own : .far }
        let places = inCountry(node)
        for road in roads(places) {
            let from = places[road.to], to = places[road.from]
            let bendX = (from.x + to.x) / 2 + (random(road.from, road.to) - 0.5) * 8, bendY = (from.y + to.y) / 2 + (random(road.to, road.from) - 0.5) * 8
            for (x0, y0, x1, y1) in [(from.x, from.y, bendX, bendY), (bendX, bendY, to.x, to.y)] {
                stroke(x0, y0 + from.radius * 0.5 + 1, x1, y1 + 1, 0x20261f, 0.4)
                stroke(x0, y0 + from.radius * 0.5, x1, y1, 0xd8cfae, 0.75)
            }
        }
        for (index, thing) in things(in: node).enumerated() {
            let place = places[index]
            if thing.isFolder, let town = thing.node {
                let scale = place.radius * Self.townReach / Double(width)
                drawTown(place.x, place.y, scale, town, owner: index)
                addDoor(index, place.x, place.y, middle.x, middle.y, scale)
            } else {
                drawHouse(alone: thing, place.x, place.y, place.radius, owner: index, most: Double(height) * 0.13)
            }
            claim(place, index)
            tags.append(.init(thing: index, x: place.x, y: place.y + place.radius + 1, width: place.radius * 2, isCentered: true, hasPlate: true))
        }
    }

    /// Every place joined to the nearest bigger one.
    func roads(_ places: [Circle]) -> [(from: Int, to: Int)] {
        places.indices.dropFirst().map { from in
            let to = (0..<from).min { hypot(places[from].x - places[$0].x, places[from].y - places[$0].y) < hypot(places[from].x - places[$1].x, places[from].y - places[$1].y) }
            return (from, to ?? 0)
        }
    }

    /// The colour of the country around a city.
    func climate(aroundCity node: Int) -> Color {
        let country = parent(of: node), planet = parent(of: parent(of: country))
        return world(of: planet).climate(land: seed(of: country) % 5, country: seed(of: node) % 5)
    }
}

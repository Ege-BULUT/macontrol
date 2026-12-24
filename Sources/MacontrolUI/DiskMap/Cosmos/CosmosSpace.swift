import CoreGraphics
import Foundation

/// Universe, galaxy and star system.
nonisolated extension CosmosPainter {
    private static let suns: [Color] = [0xffd27a, 0xfff1c9, 0xffa562, 0x9fd0ff, 0xff7d5c, 0xd9e8ff]
    private static let galaxies: [Color] = [0x5aa9ff, 0xffb060, 0x5fdbe2, 0xff7d9e, 0xffdc5a, 0xc198ff, 0x96e486, 0xb9c2d0]
    /// Orbits are circles seen from the side: this much flatter than wide.
    private static let tilt = 0.5
    /// A sun's radius as a share of the picture's height.
    private static let sunSize = 0.075

    private func sun(_ seed: Int) -> Color { Self.suns[seed % 6] }
    private var galaxyRadius: Double { min(Double(width) * 0.5, Double(height) * 0.95) }

    /// The scan root's folders have a colour each; further in, a thing's name picks it.
    private func color(of thing: CosmosThing) -> Color {
        guard let node = thing.node, depth(of: node) == 1 else { return sun(thing.seed) }
        return Self.galaxies[index(of: node, in: parent(of: node)) % 8]
    }

    /// Dark sky with two faint clouds and stars.
    func drawSpace(seed: Int, _ first: Color, _ second: Color) {
        for y in 0..<height {
            for x in 0..<width {
                let near = clouds(Double(x) / 34, Double(y) / 26, seed), far = clouds(Double(x) / 22 + 9, Double(y) / 30, seed + 5)
                var color = mix(0x05060d, first, clamp((near - 0.42) * 1.5, 0, 0.5))
                color = mix(color, second, clamp((far - 0.52) * 1.5, 0, 0.34))
                if random(x, y, seed) < 0.011 { color = mix(color, 0xffffff, 0.1 + pow(random(y, x), 3) * 0.75) }
                colors[y * width + x] = color
            }
        }
    }

    private func drawStar(_ x: Double, _ y: Double, _ radius: Double, _ color: Color, _ owner: Int?, hasRays: Bool = false) {
        let white: Color = 0xfffaf0
        for row in span(y, radius * 2.6, height) {
            for column in span(x, radius * 2.6, width) {
                let distance = hypot(Double(column) - x, Double(row) - y) / radius
                if distance < 0.62 {
                    tint(column, row, white, 1)
                } else if distance < 1 {
                    tint(column, row, mix(white, color, (distance - 0.62) / 0.38), 1)
                } else {
                    tint(column, row, color, 0.5 * pow(clamp(1 - (distance - 1) / 1.6, 0, 1), 2.4))
                }
            }
        }
        guard hasRays else { return }
        var step = 1.0
        while step < radius * 2.6 {
            for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)] { tint(x + dx * step, y + dy * step, 0xffffff, 0.75 * (1 - step / (radius * 2.6))) }
            step += 1
        }
    }

    /// Arms wound around a bright core, seen at an angle.
    private func drawSpiral(_ x: Double, _ y: Double, _ radius: Double, _ color: Color, seed: Int, strength: Double) {
        let turn = random(seed, 1) * 6.283, tilt = 0.52 + random(seed, 2) * 0.3, twist = 2.4 + random(seed, 3) * 1.8
        let arms = 2 + (random(seed, 6) * 3).rounded(.down), hasRing = random(seed, 4) > 0.72
        let cosine = cos(turn), sine = sin(turn)
        for row in span(y, radius, height) {
            for column in span(x, radius, width) {
                let dx = Double(column) - x, dy = Double(row) - y
                let u = (dx * cosine + dy * sine) / radius, v = (-dx * sine + dy * cosine) / radius / tilt
                let distance = hypot(u, v)
                guard distance < 1 else { continue }
                let wave = 0.5 + 0.5 * cos(arms * (atan2(v, u) - twist * log(distance + 0.07)))
                var light = exp(-distance * distance * 26) * 1.2 + exp(-distance * 5) * 0.4 + 0.09 * (1 - distance)
                light += wave * wave * wave * (1 - distance) * 1.05 * clamp(distance * 6, 0, 1)
                if hasRing { light += exp(-(distance - 0.68) * (distance - 0.68) * 70) * 0.6 }
                light *= 0.74 + random(column, row, seed) * 0.52
                tint(column, row, mix(color, 0xfff3dc, clamp(exp(-distance * 6) * 1.5, 0, 1)), clamp(light, 0, 1) * strength)
            }
        }
    }

    private func inGalaxy(_ node: Int) -> [Circle] {
        circles(.galaxy, node) { pack(things(in: node), in: frame, hole: Double(height) * 0.07) }
    }

    func drawUniverse(_ node: Int) {
        drawSpace(seed: seed(of: node), 0x1a2a52, 0x4a2440)
        let places = circles(.universe, node) { pack(things(in: node), in: frame) }
        for (index, thing) in things(in: node).enumerated() {
            let place = places[index], color = color(of: thing)
            if thing.isFolder, let inner = thing.node {
                drawSpiral(place.x, place.y, place.radius, color, seed: thing.seed, strength: 1)
                let scale = place.radius / galaxyRadius
                for (star, circle) in zip(things(in: inner), inGalaxy(inner)) {
                    let x = place.x + (circle.x - middle.x) * scale, y = place.y + (circle.y - middle.y) * scale
                    tint(x, y, mix(sun(star.seed), 0xffffff, 0.5), 0.95)
                    if circle.radius * scale > 1.6 { for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)] { tint(x + dx, y + dy, sun(star.seed), 0.45) } }
                }
                addDoor(index, place.x, place.y, middle.x, middle.y, scale)
            } else {
                drawStar(place.x, place.y, max(1.4, place.radius * 0.36), color, nil, hasRays: true)
            }
            nameBelow(index, place)
        }
    }

    private func nameBelow(_ index: Int, _ place: Circle) {
        claim(place, index)
        tags.append(.init(thing: index, x: place.x, y: place.y + place.radius + 1, width: place.radius * 2, isCentered: true))
    }

    private func inSystem(_ node: Int) -> [Circle] {
        circles(.system, node) { pack(things(in: node), in: frame, hole: Double(height) * (Self.sunSize + 0.125), most: 0.25) }
    }

    /// A sun with its planets on their orbits, `scale` times as large as the star system scene.
    private func drawOrbits(_ x: Double, _ y: Double, _ scale: Double, sunSeed: Int, _ node: Int, _ owner: Int?) {
        let things = things(in: node), places = inSystem(node)
        for place in places {
            let dx = (place.x - middle.x) * scale, dy = (place.y - middle.y) * scale, reach = hypot(dx, dy / Self.tilt)
            for step in 0..<Int((reach * 7).rounded(.up)) where scale < 0.5 || step % 3 != 0 {
                let angle = Double(step) / (reach * 7).rounded(.up) * 6.283
                tint(x + cos(angle) * reach, y + sin(angle) * reach * Self.tilt, 0xbfd0f2, 0.17)
            }
        }
        drawStar(x, y, max(1, Double(height) * Self.sunSize * scale * (scale < 0.5 ? 1.5 : 1)), sun(sunSeed), owner)
        for (index, thing) in things.enumerated() {
            let px = x + (places[index].x - middle.x) * scale, py = y + (places[index].y - middle.y) * scale, radius = places[index].radius * scale
            if radius < 1.3 {
                let size = radius < 0.75 ? 1 : 2
                for a in 0..<size { for b in 0..<size { dot(px + Double(a), py + Double(b), thing.isFolder ? CosmosWorld.look(thing.seed).dot : 0xa7a9b0) } }
            } else if thing.isFolder, let planet = thing.node {
                drawGlobe(px, py, radius, planet, owner: owner ?? index)
            } else {
                drawMoon(px, py, radius, seed: thing.seed, owner ?? index)
            }
        }
    }

    func drawGalaxy(_ node: Int) {
        let seed = seed(of: node)
        drawSpace(seed: seed, 0x18264a, 0x3d2a4c)
        let color = depth(of: node) == 1 ? Self.galaxies[index(of: node, in: parent(of: node)) % 8] : sun(seed)
        drawSpiral(middle.x, middle.y, galaxyRadius, color, seed: seed, strength: 0.42)
        // The galaxy around you is not one of its things.
        backdrop.update(repeating: true)
        let places = inGalaxy(node)
        for (index, thing) in things(in: node).enumerated() {
            let place = places[index]
            if thing.isFolder, let system = thing.node {
                let scale = place.radius * 2 / Double(width)
                drawOrbits(place.x, place.y, scale, sunSeed: thing.seed, system, index)
                addDoor(index, place.x, place.y, middle.x, middle.y, scale)
            } else {
                drawStar(place.x, place.y, max(1.2, place.radius * 0.38), sun(thing.seed), index, hasRays: true)
            }
            nameBelow(index, place)
        }
    }

    func drawSystem(_ node: Int) {
        let seed = seed(of: node)
        drawSpace(seed: seed, 0x162547, 0x3a2a44)
        drawOrbits(middle.x, middle.y, 1, sunSeed: seed, node, nil)
        let places = inSystem(node)
        for (index, thing) in things(in: node).enumerated() {
            nameBelow(index, places[index])
            if thing.isFolder { addDoor(index, places[index].x, places[index].y, middle.x, middle.y, places[index].radius / globeRadius) }
        }
    }

    /// A file beside planets: grey, with craters.
    private func drawMoon(_ x: Double, _ y: Double, _ radius: Double, seed: Int, _ owner: Int) {
        for row in span(y, radius, height) {
            for column in span(x, radius, width) {
                let nx = (Double(column) - x) / radius, ny = (Double(row) - y) / radius, square = nx * nx + ny * ny
                guard square <= 1 else { continue }
                let height = (1 - square).squareRoot()
                var color = mix(0x9a9ca4, 0x6b6d76, clamp((clouds(nx * 2.4 + 5, ny * 2.4, seed) - 0.4) * 3, 0, 1))
                if clouds(nx * 5, ny * 5, seed + 3) < 0.36 { color = mix(color, 0x3f4148, 0.6) }
                let light = clamp(0.2 + (-nx * 0.6 - ny * 0.4 + height * 0.6) * 0.95, 0.07, 1.1)
                tint(column, row, mix(0x04050b, color, min(1, light)), square > 0.9 ? 0.8 : 1, owner)
            }
        }
    }
}

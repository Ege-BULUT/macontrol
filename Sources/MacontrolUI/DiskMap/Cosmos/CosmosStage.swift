import Foundation

/// Where the acts of `CosmosFall` play: the picture's pixels, and pens for things that move over it. Every act is a
/// function of the time alone, so a slow terminal skips frames and nothing else changes.
nonisolated final class CosmosStage {
    typealias Color = UInt32
    typealias Point = (x: Double, y: Double)

    var pixels: [Color]
    let width: Int
    let height: Int
    /// A hundredth of the height: acts are as large in a terminal as in a window.
    let unit: Double

    init(_ pixels: [Color], width: Int, height: Int) {
        (self.pixels, self.width, self.height) = (pixels, width, height)
        unit = Double(min(height, width)) / 100
    }

    // MARK: Pens

    func random(_ a: Int, _ b: Int = 0, _ c: Int = 0) -> Double { Pixel.random(a, b, c) }
    func smooth(_ from: Double, _ to: Double, _ value: Double) -> Double { Pixel.smooth(from, to, value) }
    func mix(_ a: Color, _ b: Color, _ share: Double) -> Color { Pixel.mix(a, b, share) }

    func dot(_ x: Int, _ y: Int, _ color: Color, _ share: Double = 1) {
        guard x >= 0, y >= 0, x < width, y < height, share > 0 else { return }
        let index = y * width + x
        pixels[index] = share >= 1 ? color : Pixel.mix(pixels[index], color, share)
    }

    /// The whole pixels from `low` to `high` that are in the picture.
    func span(_ low: Double, _ high: Double, _ limit: Int) -> Range<Int> {
        guard low.isFinite, high.isFinite else { return 0..<0 }
        let first = Int(Pixel.clamp((low - 0.5).rounded(.up), 0, Double(limit))), last = Int(Pixel.clamp((high - 0.5).rounded(.down) + 1, 0, Double(limit)))
        return first..<max(first, last)
    }

    func rect(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ color: Color, _ share: Double = 1) {
        for y in span(y0, y1, height) { for x in span(x0, x1, width) { dot(x, y, color, share) } }
    }

    func disc(_ x: Double, _ y: Double, _ radius: Double, _ color: Color, _ share: Double = 1, flat: Double = 1) {
        // One pixel is the least that shows.
        guard radius >= 0.75 else { return dot(Int(x.rounded(.down)), Int(y.rounded(.down)), color, share * min(1, radius / 0.75)) }
        for row in span(y - radius * flat, y + radius * flat, height) {
            let down = (Double(row) + 0.5 - y) / flat, half = max(0, radius * radius - down * down).squareRoot()
            for column in span(x - half, x + half, width) { dot(column, row, color, share) }
        }
    }

    /// Light that is strongest in the middle.
    func glow(_ x: Double, _ y: Double, _ radius: Double, _ color: Color, _ strength: Double, flat: Double = 1) {
        guard strength > 0, radius > 0 else { return }
        for row in span(y - radius * flat, y + radius * flat, height) {
            for column in span(x - radius, x + radius, width) {
                let away = hypot(Double(column) + 0.5 - x, (Double(row) + 0.5 - y) / flat) / radius
                if away < 1 { dot(column, row, color, min(1, strength * (1 - away) * (1 - away))) }
            }
        }
    }

    /// A line with round ends, `from` and `to` thick at its ends.
    func line(_ a: Point, _ b: Point, _ from: Double, _ color: Color, _ share: Double = 1, to: Double? = nil) {
        let to = to ?? from, dx = b.x - a.x, dy = b.y - a.y, square = dx * dx + dy * dy, most = max(from, to, 0.5)
        guard square > 0 else { return disc(a.x, a.y, from, color, share) }
        for row in span(min(a.y, b.y) - most, max(a.y, b.y) + most, height) {
            let y = Double(row) + 0.5 - a.y
            // Only the part of the row near the line, or a long one would look at the whole picture.
            var low = min(a.x, b.x) - most, high = max(a.x, b.x) + most
            if abs(dy) > 1e-6 {
                let ends = [(y - most * 1.5) / dy, (y + most * 1.5) / dy].map { a.x + Pixel.clamp($0, 0, 1) * dx }
                let reach = most * (1 + abs(dx / dy))
                low = max(low, min(ends[0], ends[1]) - reach)
                high = min(high, max(ends[0], ends[1]) + reach)
            }
            for column in span(low, high, width) {
                let x = Double(column) + 0.5 - a.x, way = Pixel.clamp((x * dx + y * dy) / square, 0, 1), radius = max(0.5, from + (to - from) * way)
                let u = x - way * dx, v = y - way * dy
                if u * u + v * v <= radius * radius { dot(column, row, color, share) }
            }
        }
    }

    func polygon(_ points: [Point], _ color: Color, _ share: Double = 1) {
        guard let top = points.map(\.y).min(), let bottom = points.map(\.y).max() else { return }
        for row in span(top, bottom, height) {
            let y = Double(row) + 0.5
            var cuts: [Double] = []
            for index in points.indices {
                let a = points[index], b = points[(index + 1) % points.count]
                if (a.y <= y) != (b.y <= y) { cuts.append(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x)) }
            }
            cuts.sort()
            for pair in stride(from: 0, to: cuts.count - 1, by: 2) { for column in span(cuts[pair], cuts[pair + 1], width) { dot(column, row, color, share) } }
        }
    }

    /// Everything gets this colour by `share`.
    func shade(_ color: Color, _ share: Double) {
        guard share > 0 else { return }
        for index in pixels.indices { pixels[index] = Pixel.mix(pixels[index], color, share) }
    }

    // MARK: The thing itself

    /// The thing's own pixels at another place: moved, turned and stretched around its middle. `isLight` keeps the
    /// brighter pixel, for things in space whose edge is sky.
    func draw(
        _ target: CosmosFall.Target, of picture: CosmosPicture, x: Double = 0, y: Double = 0, scaleX: Double = 1, scaleY: Double = 1, turn: Double = 0, isLight: Bool = false,
        paint: ((Int, Int, Color) -> Color?)? = nil
    ) {
        guard scaleX > 0.01, scaleY > 0.01 else { return }
        let middleX = target.centerX + x, middleY = target.centerY + y, cosine = cos(turn), sine = sin(turn)
        let halfX = turn == 0 ? target.width / 2 * scaleX : target.radius * 1.5 * max(scaleX, scaleY), halfY = turn == 0 ? target.height / 2 * scaleY : halfX
        for row in span(middleY - halfY, middleY + halfY, height) {
            for column in span(middleX - halfX, middleX + halfX, width) {
                let dx = Double(column) + 0.5 - middleX, dy = Double(row) + 0.5 - middleY
                let fromX = Int((target.centerX + (dx * cosine + dy * sine) / scaleX).rounded(.down)), fromY = Int((target.centerY + (dy * cosine - dx * sine) / scaleY).rounded(.down))
                guard target.x.contains(fromX), target.y.contains(fromY), Int(picture.owners[fromY * width + fromX]) == target.thing else { continue }
                var color = picture.colors[fromY * width + fromX]
                if let paint {
                    guard let painted = paint(fromX, fromY, color) else { continue }
                    color = painted
                }
                if isLight {
                    let old = pixels[row * width + column]
                    color = max(old & 0xff0000, color & 0xff0000) | max(old & 0xff00, color & 0xff00) | max(old & 0xff, color & 0xff)
                }
                dot(column, row, color)
            }
        }
    }

    func play(_ target: CosmosFall.Target, at time: Double, of picture: CosmosPicture) {
        switch target.act {
        case .press: press(target, time, picture)
        case .movers: movers(target, time, picture)
        case .wreckers: wreckers(target, time, picture)
        case .laser: laser(target, time, picture)
        case .fleet: fleet(target, time, picture)
        case .machineMoon: machineMoon(target, time, picture)
        case .visitor: visitor(target, time, picture)
        case .cat: cat(target, time, picture)
        }
    }

    // MARK: Things more than one act needs

    /// Smoke or dust: soft balls that rise and grow. `share` is how much of its life is over.
    func dust(_ x: Double, _ y: Double, _ reach: Double, _ share: Double, _ color: Color, seed: Int, count: Int = 16) {
        guard share > 0, share < 1 else { return }
        for index in 0..<count {
            let side = random(seed, index, 1) * 2 - 1, lift = random(seed, index, 2), size = reach * (0.16 + random(seed, index, 3) * 0.24) * (0.4 + share)
            let tone = mix(color, index % 2 == 0 ? 0xffffff : 0x000000, random(seed, index, 4) * 0.22)
            disc(x + side * reach * (0.35 + share * 0.9), y - lift * reach * share * 0.9 - size * 0.3, size, tone, 0.75 * (1 - share) * min(1, share * 8))
        }
    }

    /// Pieces that fly off and fall down.
    func debris(_ x: Double, _ y: Double, _ speed: Double, _ time: Double, _ colors: [Color], seed: Int, count: Int = 14, gravity: Double = 1, floor: Double? = nil, life: Double = 1.1) {
        guard time > 0, time < life else { return }
        for index in 0..<count {
            let angle = random(seed, index, 5) * 2 * .pi, fast = speed * (0.35 + random(seed, index, 6))
            let down = y + sin(angle) * fast * time - (gravity > 0 ? fast * 0.6 * time : 0) + gravity * speed * 1.9 * time * time
            let size = unit * (0.4 + random(seed, index, 7) * 0.9) * (gravity > 0 ? 1 : 1 - time / life)
            disc(x + cos(angle) * fast * time, min(down, floor ?? .infinity), size, colors[index % colors.count], 1 - smooth(life * 0.7, life, time))
        }
    }

    /// A star that bursts: a flash, a ring and glowing pieces. `time` counts from the burst.
    func burst(_ x: Double, _ y: Double, _ radius: Double, _ time: Double, _ color: Color, seed: Int) {
        guard time > 0, time < 1.5 else { return }
        let grown = 1 - pow(1 - min(1, time / 1.4), 3)
        glow(x, y, radius * (1.2 + grown * 3), mix(0xffffff, color, min(1, time * 2)), 1.6 * (1 - smooth(0.1, 1.2, time)))
        for step in 0..<Int(max(24, radius * 12)) {
            let angle = Double(step) / max(24, radius * 12).rounded(.down) * 2 * .pi, reach = radius * (0.6 + grown * 3.2)
            disc(x + cos(angle) * reach, y + sin(angle) * reach * 0.42, max(0.5, unit * 0.5 * (1 - grown)), mix(0xffffff, color, 0.4), 0.9 * (1 - smooth(0.5, 1.4, time)))
        }
        debris(x, y, radius * 2.4, time, [0xffffff, color, mix(color, 0x401008, 0.5)], seed: seed, count: 46, gravity: 0, life: 1.5)
    }
}

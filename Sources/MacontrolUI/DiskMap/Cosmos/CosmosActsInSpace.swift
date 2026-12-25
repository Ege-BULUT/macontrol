import Foundation

/// The acts for a planet, a sun, a star system and a galaxy.
nonisolated extension CosmosStage {
    // MARK: A planet: the fleet

    func fleet(_ target: CosmosFall.Target, _ time: Double, _ picture: CosmosPicture) {
        let radius = target.radius, count = 28, blast = 3.45, goal: Point = (target.centerX, target.centerY)
        let size = Pixel.clamp(radius * 0.42, unit * 4.5, unit * 9)
        struct Ship { var x, y, nose, size, arrival, leave: Double; var isBehind: Bool }
        // Three shells around the planet; the ones above its middle are behind it.
        let ships = (0..<count).map { index in
            let angle = Double(index) / Double(count) * 2 * .pi + (random(target.seed, index) - 0.5) * 0.16, shell = 1 + Double(index % 3) * 0.3
            let far = (radius + size * 1.7) * shell + unit * 3, x = goal.x + cos(angle) * far * 1.25, y = goal.y + sin(angle) * far * 0.8
            return Ship(x: x, y: y, nose: atan2(goal.y - y, goal.x - x), size: size * (0.8 + Double(index % 3) * 0.16 + (index % 9 == 0 ? 0.45 : 0)), arrival: 0.05 + random(target.seed, index, 2) * 0.75, leave: 4.15 + random(target.seed, index, 3) * 0.45, isBehind: sin(angle) < -0.25)
        }
        func fly(_ ship: Ship) {
            let back: Point = (-cos(ship.nose), -sin(ship.nose)), long = Double(width)
            if time < ship.arrival {
                // Out of warp: a streak that gets shorter and ends in the ship.
                let way = Pixel.clamp((time - ship.arrival + 0.22) / 0.22, 0, 1)
                if way > 0 { line((ship.x + back.x * long * (1 - way) * 0.5, ship.y + back.y * long * (1 - way) * 0.5), (ship.x + back.x * long * (1 - way), ship.y + back.y * long * (1 - way)), 0.6, 0xcfe4ff, 0.8) }
            } else if time < ship.leave {
                let settled = min(1, (time - ship.arrival) / 0.25), drift = (1 - settled) * (1 - settled) * unit * 6
                glow(ship.x, ship.y, ship.size * 1.6, 0xbfdcff, 0.9 * (1 - settled))
                wedge(ship.x + back.x * drift, ship.y + back.y * drift, ship.nose, ship.size)
            } else {
                let way = (time - ship.leave) / 0.25
                if way < 1 { line((ship.x - back.x * long * way * way, ship.y - back.y * long * way * way), (ship.x - back.x * long * way, ship.y - back.y * long * way), 0.6, 0xcfe4ff, 0.8 * (1 - way)) }
            }
        }
        for ship in ships where ship.isBehind { fly(ship) }

        let heat = smooth(1.1, blast, time)
        if time < blast {
            let swell = 1 + 0.1 * smooth(3, blast, time), shake = heat * heat * unit * 0.8 * sin(time * 80)
            draw(target, of: picture, x: shake, scaleX: swell, scaleY: swell, isLight: true) { [self] x, y, color in
                // Cracks run over it and glow.
                let crack = abs(Pixel.clouds(Double(x) / max(2, radius * 0.22), Double(y) / max(2, radius * 0.22), target.seed) - 0.5)
                let isPlanet = !picture.backdrop[y * width + x]
                return isPlanet ? mix(mix(color, 0xc03014, heat * 0.45), 0xffd070, crack < heat * 0.09 ? heat : 0) : color
            }
            glow(goal.x, goal.y, radius * 1.7, 0xff6a30, heat * heat * 0.6)
        } else {
            shatter(target, of: picture, time - blast)
            burst(goal.x, goal.y, radius, time - blast, 0xffa048, seed: target.seed)
        }
        if time > 1, time < blast {
            for (index, ship) in ships.enumerated() {
                let beat = time * 2.6 + random(target.seed, index, 4), way = beat.truncatingRemainder(dividingBy: 1) * 1.3, shot = Int(beat)
                let end: Point = (goal.x + (random(index, shot, 1) - 0.5) * radius * 1.3, goal.y + (random(index, shot, 2) - 0.5) * radius * 1.3), color: Color = index % 4 == 0 ? 0xff5a48 : 0x7dffa0
                if way < 1 {
                    let tail = max(0, way - 0.3)
                    line((ship.x + (end.x - ship.x) * tail, ship.y + (end.y - ship.y) * tail), (ship.x + (end.x - ship.x) * way, ship.y + (end.y - ship.y) * way), max(0.5, unit * 0.4), color)
                } else {
                    glow(end.x, end.y, unit * 5, 0xffc070, (1.3 - way) * 3)
                }
            }
        }
        for ship in ships where !ship.isBehind { fly(ship) }
    }

    /// A long wedge with a split bow, a fin and three engines.
    private func wedge(_ x: Double, _ y: Double, _ nose: Double, _ size: Double) {
        let cosine = cos(nose), sine = sin(nose), flip = cosine < 0 ? -1.0 : 1
        func at(_ along: Double, _ side: Double) -> Point { (x + (along * cosine - side * flip * sine) * size, y + (along * sine + side * flip * cosine) * size) }
        for engine in [-0.28, 0, 0.28] { let place = at(-0.78, engine); glow(place.x, place.y, size * 0.45, 0x6fb8ff, 1) }
        polygon([at(1.15, -0.05), at(-0.75, -0.52), at(-0.62, 0), at(0.95, 0)], 0xd3d9e2)
        polygon([at(1.15, 0.05), at(0.95, 0), at(-0.62, 0), at(-0.75, 0.52)], 0x7a8494)
        guard size > 3 else { return }
        polygon([at(0.1, 0), at(-0.5, -0.16), at(-0.55, 0.14)], 0x4e5766)
        polygon([at(-0.32, -0.08), at(-0.55, -0.42), at(-0.62, -0.08)], 0xaab3c1)
        line(at(0.8, 0), at(-0.55, 0), 0.4, 0x39414e, 0.8)
    }

    /// The thing breaks into pieces that fly apart.
    private func shatter(_ target: CosmosFall.Target, of picture: CosmosPicture, _ time: Double) {
        let share = time / 1.4, cell = max(2, target.radius * 0.3)
        guard share < 1 else { return }
        for y in target.y {
            for x in target.x where Int(picture.owners[y * width + x]) == target.thing && !picture.backdrop[y * width + x] {
                let column = Int(Double(x) / cell + Pixel.noise(Double(y) / cell, 3, target.seed)), row = Int(Double(y) / cell + Pixel.noise(Double(x) / cell, 7, target.seed))
                let middleX = (Double(column) + 0.5) * cell - target.centerX, middleY = (Double(row) + 0.5) * cell - target.centerY, fast = 1.5 + random(column, row, target.seed) * 2.4
                let grown = fast * (1 - pow(1 - share, 2)), color = mix(picture.colors[y * width + x], 0xff7a30, 0.6 * (1 - share))
                dot(Int((Double(x) + middleX * grown).rounded()), Int((Double(y) + middleY * grown).rounded()), color, 1 - smooth(0.45, 1, share))
            }
        }
    }

    // MARK: A sun: the machine moon

    func machineMoon(_ target: CosmosFall.Target, _ time: Double, _ picture: CosmosPicture) {
        let goal: Point = (target.centerX, target.centerY), side = goal.x < Double(width) / 2 ? 1.0 : -1.0, size = unit * 19, blast = 3.45
        let star = Pixel.clamp(target.radius * 0.6, unit * 3, unit * 16)
        let away = (1 - smooth(0, 1.35, time)) + smooth(4.45, 5.15, time)
        let moon: Point = (Pixel.clamp(goal.x + side * unit * 62, size * 1.15, Double(width) - size * 1.15) + side * away * unit * 110, Pixel.clamp(goal.y - unit * 20, size * 1.2, Double(height) - size * 1.2))
        if time < blast {
            let heat = smooth(2.75, blast, time), beat = 1 + heat * 0.35 + sin(time * 40) * heat * 0.05
            draw(target, of: picture, scaleX: beat, scaleY: beat, isLight: true) { [self] x, y, color in picture.backdrop[y * width + x] ? color : mix(color, 0xffffff, heat * 0.5) }
            glow(goal.x, goal.y, star * (1.5 + heat * 2), 0xffe6b0, heat)
        } else {
            burst(goal.x, goal.y, star, time - blast, 0xffc04a, seed: target.seed)
            // Rays through the dark.
            let ray = 1 - smooth(0.05, 0.9, time - blast)
            for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)] { line(goal, (goal.x + dx * star * 9, goal.y + dy * star * 9), unit * 0.9, 0xfff4d8, ray, to: 0.5) }
        }
        guard away < 1 else { return }
        // The eye looks at the sun; the beams meet in front of it.
        let toSun = hypot(goal.x - moon.x, goal.y - moon.y), u = (x: (goal.x - moon.x) / toSun, y: (goal.y - moon.y) / toSun)
        let eye: Point = (moon.x + u.x * size * 0.5, moon.y + u.y * size * 0.5 - size * 0.16), focus: Point = (moon.x + u.x * size * 1.3, moon.y + u.y * size * 1.3)
        moonBody(moon, size, eye, charge: smooth(1.4, 2.7, time) * (1 - smooth(blast, blast + 0.5, time)), time: time)
        let charge = smooth(1.45, 2.65, time) * (1 - smooth(blast, blast + 0.45, time))
        guard charge > 0 else { return }
        for ray in 0..<6 {
            let angle = Double(ray) * .pi / 3 + 0.3, from: Point = (eye.x + cos(angle) * size * 0.27, eye.y + sin(angle) * size * 0.27)
            line(from, (from.x + (focus.x - from.x) * min(1, charge * 1.6), from.y + (focus.y - from.y) * min(1, charge * 1.6)), max(0.5, unit * 0.55), 0x9ff0c0, charge)
        }
        glow(focus.x, focus.y, unit * 12 * charge, 0x8affb8, charge)
        disc(focus.x, focus.y, unit * 2.4 * charge, 0xf2fff6)
        let fire = smooth(2.65, 2.95, time)
        if fire > 0 {
            let head: Point = (focus.x + (goal.x - focus.x) * fire, focus.y + (goal.y - focus.y) * fire), thick = unit * 2 * charge
            line(focus, head, thick * 2, 0x59e890, 0.4)
            line(focus, head, thick, 0xa8ffc8, 0.95)
            line(focus, head, thick * 0.4, 0xffffff)
        }
    }

    /// A ball of steel plates. One side is still scaffolding, and the eye is a six-sided iris.
    private func moonBody(_ moon: Point, _ size: Double, _ eye: Point, charge: Double, time: Double) {
        for row in span(moon.y - size, moon.y + size, height) {
            for column in span(moon.x - size, moon.x + size, width) {
                let x = (Double(column) + 0.5 - moon.x) / size, y = (Double(row) + 0.5 - moon.y) / size, square = x * x + y * y
                guard square < 1 else { continue }
                let z = (1 - square).squareRoot(), along = atan2(x, z) * 5.5, up = asin(y) * 7
                let plate = random(Int(along.rounded(.down)), Int(up.rounded(.down)), 77)
                var color = mix(0x8f97a3, 0x6a727f, plate)
                let seam = min(along - along.rounded(.down), up - up.rounded(.down))
                if seam < 0.09 { color = mix(color, 0x3b424d, 0.7) }
                // The trench all around, with lit windows.
                if abs(y - 0.08) < 0.045 { color = random(column, row, 3) < 0.2 ? 0xffe2a0 : 0x2a303a }
                if plate < 0.3, random(column, row, 5) < 0.05 { color = 0xffe9b8 }
                // Below, on the far side, the ribs show.
                if y > 0.42, (moon.x < eye.x ? -x : x) > 0.1, seam > 0.24 { color = 0x14181f }
                let light = Pixel.clamp(0.25 + (-x * 0.35 - y * 0.55 + z * 0.65), 0.12, 1.05)
                dot(column, row, mix(0x05070c, color, min(1, light)))
            }
        }
        let radius = size * 0.29
        func hexagon(_ radius: Double) -> [Point] { (0..<6).map { (eye.x + cos(Double($0) * .pi / 3 + 0.3) * radius, eye.y + sin(Double($0) * .pi / 3 + 0.3) * radius) } }
        polygon(hexagon(radius * 1.12), 0x3b424d)
        polygon(hexagon(radius), 0x59616e)
        polygon(hexagon(radius * 0.62), 0x2b313b)
        polygon(hexagon(radius * 0.25), mix(0x11151b, 0xb8ffd4, charge))
        for blade in hexagon(radius * 0.98) { line(blade, eye, 0.4, 0x2b313b) }
        glow(eye.x, eye.y, radius * 1.5, 0x8affb8, charge * 0.7)
    }

    // MARK: A star system: the visitor

    /// Something very old that looks after galaxies its own way: a tall body with a long coiled tail, wings like blades
    /// and arms that can hold a sun. Only its outline shows, in front of the light.
    func visitor(_ target: CosmosFall.Target, _ time: Double, _ picture: CosmosPicture) {
        let goal: Point = (target.centerX, target.centerY), arrive = smooth(0.5, 1.7, time), leave = smooth(4.5, 5.5, time), taken = smooth(2.6, 4.05, time)
        shade(0x03040a, 0.55 * smooth(0, 0.7, time) * (1 - smooth(4.7, 5.6, time)))
        // The light behind it, with slow rays.
        let light = smooth(0.1, 1.2, time) * (1 - smooth(4.05, 4.5, time)), far = unit * 58
        glow(goal.x, goal.y, far, 0xffc878, 0.95 * light)
        glow(goal.x, goal.y, far * 0.5, 0xfff0cc, 0.9 * light)
        for ray in 0..<14 {
            let angle = Double(ray) / 14 * 2 * .pi + time * 0.12, reach = far * (0.75 + 0.35 * sin(time * 1.3 + Double(ray) * 2))
            polygon([goal, (goal.x + cos(angle - 0.05) * reach, goal.y + sin(angle - 0.05) * reach), (goal.x + cos(angle + 0.05) * reach, goal.y + sin(angle + 0.05) * reach)], 0xffdca0, 0.13 * light)
        }
        if arrive > 0, leave < 1 {
            // Its rim catches the light first, then comes the dark shape.
            let shape = visitorShape(goal, open: smooth(0.9, 2.1, time), reach: smooth(1.7, 2.6, time) * (1 - leave * 0.6), time: time, size: unit * 0.72 * (1 - leave * 0.65), lift: (1 - arrive) * unit * 26 - leave * unit * 34)
            let share = arrive * (1 - leave)
            for part in shape { part.draw(self, max(1, unit * 0.55), mix(0x2a2030, 0xffca80, light), share * 0.9) }
            for part in shape { part.draw(self, 0, 0x07060d, share) }
            for (index, orbit) in [0.0, 2.1, 4.2].enumerated() {
                let angle = orbit + time * 1.1, x = goal.x + cos(angle) * unit * 33, y = goal.y - unit * 6 + sin(angle) * unit * 9
                disc(x, y, unit * (2 + Double(index) * 0.4), 0x07060d, share)
                disc(x - unit * 0.5, y - unit * 0.6, unit * 0.7, 0xffdca0, share * light)
            }
        }
        // The system turns, shrinks and ends between its hands.
        if taken < 1 {
            let scale = 1 - taken * 0.97
            draw(target, of: picture, scaleX: scale, scaleY: scale, turn: taken * taken * 9, isLight: true) { [self] x, y, color in
                // Only its worlds, or its sky would lie over the figure.
                time > 0.5 && picture.backdrop[y * width + x] ? nil : color
            }
            if taken > 0 {
                for thread in 0..<18 {
                    let age = (time * 1.4 + random(target.seed, thread)).truncatingRemainder(dividingBy: 1), angle = random(target.seed, thread, 1) * 2 * .pi + age * 4, reach = target.radius * 1.2 * (1 - age)
                    disc(goal.x + cos(angle) * reach, goal.y + sin(angle) * reach, unit * 0.5, 0xffe8b8, age * (1 - taken * 0.5))
                }
            }
        }
        let snap = smooth(3.85, 4.05, time) * (1 - smooth(4.05, 4.7, time))
        glow(goal.x, goal.y, unit * 16, 0xffffff, snap * 1.3)
        disc(goal.x, goal.y, unit * 1.6 * snap, 0xffffff)
    }

    private enum Part {
        case line(Point, Point, Double, Double)
        case shape([Point])

        func draw(_ stage: CosmosStage, _ rim: Double, _ color: Color, _ share: Double) {
            switch self {
            case .line(let a, let b, let from, let to): stage.line(a, b, from + rim, color, share, to: to + rim)
            case .shape(let points):
                stage.polygon(points, color, share)
                if rim > 0 { for index in points.indices { stage.line(points[index], points[(index + 1) % points.count], rim, color, share) } }
            }
        }
    }

    private func visitorShape(_ goal: Point, open: Double, reach: Double, time: Double, size: Double, lift: Double) -> [Part] {
        var parts: [Part] = []
        let breath = sin(time * 2) * 0.6
        /// From its heart, in hundredths of the picture's height.
        func at(_ x: Double, _ y: Double) -> Point { (goal.x + x * size, goal.y + (y + breath) * size + lift) }
        // Wings: four blades on each side that unfold like a fan.
        for side in [-1.0, 1] {
            for blade in 0..<4 {
                let angle = -1.35 + Double(blade) * 0.52 * open + sin(time * 1.6 + Double(blade)) * 0.03, long = (46 - Double(blade) * 6) * (0.35 + 0.65 * open), wide = 0.11
                let root = (x: side * 3, y: -13 + Double(blade) * 2.5)
                func tip(_ turn: Double, _ share: Double) -> Point { at(root.x + side * cos(angle + turn) * long * share, root.y + sin(angle + turn) * long * share) }
                parts.append(.shape([at(root.x, root.y), tip(-wide, 0.55), tip(0.02, 1), tip(wide, 0.6)]))
            }
        }
        // The tail: a chain that curls under the body.
        var last = at(0, 8)
        for step in 1...16 {
            let way = Double(step) / 16, curl = way * way * 5.2 + sin(time * 1.4) * 0.12
            let next = at(sin(curl) * (4 + way * 13), 8 + way * 30 - (1 - cos(curl)) * 5)
            parts.append(.line(last, next, (4.2 - way * 3.4) * size, (4.2 - (way + 1.0 / 16) * 3.4) * size))
            last = next
        }
        // Body, neck and a narrow head with a crest that sweeps back.
        parts.append(.line(at(0, -15), at(0, 9), 5.2 * size, 3.8 * size))
        parts.append(.line(at(0, -14), at(0, -27), 2.3 * size, 1.5 * size))
        parts.append(.shape([at(0, -24), at(-3.4, -30), at(-2.2, -35), at(0, -37.5), at(2.2, -35), at(3.4, -30)]))
        for side in [-1.0, 1] {
            parts.append(.shape([at(side * 1.5, -34), at(side * 9, -45), at(side * 3.6, -31)]))
            parts.append(.line(at(side * 1.5, -25), at(side * 5, -19), 0.7 * size, 0.3 * size))
            // Two pairs of thin arms: the upper ones hold the light, the lower ones wait.
            let hand = (x: side * (24 - 15 * reach), y: 8 - 6 * reach)
            parts.append(.line(at(side * 4, -12), at(side * 19, -5), 1.5 * size, 1 * size))
            parts.append(.line(at(side * 19, -5), at(hand.x, hand.y), 1 * size, 0.7 * size))
            for finger in 0..<4 { parts.append(.line(at(hand.x, hand.y), at(hand.x - side * (4 + Double(finger % 2)), hand.y - 4 + Double(finger) * 2.6), 0.55 * size, 0.3 * size)) }
            parts.append(.line(at(side * 4, -4), at(side * 13, 6), 1.1 * size, 0.8 * size))
            parts.append(.line(at(side * 13, 6), at(side * 9, 15), 0.8 * size, 0.4 * size))
        }
        return parts
    }

    // MARK: A galaxy: the cat

    struct Coat: Equatable {
        enum Pattern: Int, CaseIterable { case orange, tuxedo, tabby, mackerel, grey, white }
        var pattern: Pattern
        var hasSock: Bool

        init(seed: Int) {
            pattern = Pattern.allCases[Int(Pixel.random(seed, 1) * 6)]
            hasSock = Pixel.random(seed, 2) < 0.5
        }

        var fur: Color { [0xe8903a, 0x1f1f26, 0x9b9aa0, 0x8a6a48, 0x6f7885, 0xf1ece4][pattern.rawValue] }
        var stripe: Color? { [0xb8601c, nil, 0x55555e, 0x3c2a1c, nil, nil][pattern.rawValue] }
        var paw: Color { hasSock ? 0xf7f3ec : fur }
        var pads: Color { pattern == .tuxedo && !hasSock ? 0x4a3a40 : 0xf0a0a4 }
    }

    /// Where the paw comes from, and where it pushes the galaxy: two places on the edge, never the same way twice.
    func way(of target: CosmosFall.Target) -> (from: Point, to: Point) {
        let turn = random(target.seed, 3) * 2 * .pi, bend = (random(target.seed, 4) - 0.5) * 1.5, far = hypot(Double(width), Double(height)) / 2
        func edge(_ angle: Double, _ more: Double) -> Point {
            let dx = cos(angle), dy = sin(angle)
            let x = dx > 0 ? (Double(width) - target.centerX) / dx : dx < 0 ? -target.centerX / dx : .infinity, y = dy > 0 ? (Double(height) - target.centerY) / dy : dy < 0 ? -target.centerY / dy : .infinity
            let reach = min(x, y, far * 4) + more
            return (target.centerX + dx * reach, target.centerY + dy * reach)
        }
        return (edge(turn + .pi, unit * 25), edge(turn + bend, target.radius * 1.6 + unit * 14))
    }

    func cat(_ target: CosmosFall.Target, _ time: Double, _ picture: CosmosPicture) {
        let (from, to) = way(of: target), coat = Coat(seed: target.seed), goal: Point = (target.centerX, target.centerY)
        let far = max(1, hypot(to.x - goal.x, to.y - goal.y)), u = (x: (to.x - goal.x) / far, y: (to.y - goal.y) / far)
        // It reaches in, taps twice to see what that is, then pushes.
        let taps = time > 0.6 && time < 1.2 ? abs(sin((time - 0.6) / 0.6 * 2 * .pi)) : 0, push = pow(Pixel.clamp((time - 1.2) / 0.75, 0, 1), 2), back = smooth(1.98, 2.5, time)
        let moved: Point = (u.x * (far * push + unit * 2 * (1 - taps) * (time > 0.75 ? 1 : 0)), u.y * (far * push + unit * 2 * (1 - taps) * (time > 0.75 ? 1 : 0)))
        if push < 1 { draw(target, of: picture, x: moved.x, y: moved.y, turn: push * 2.5 + (time > 0.75 ? 0.06 * sin(time * 9) : 0), isLight: true) }
        let size = Pixel.clamp(target.radius * 0.5, unit * 7, unit * 13), hold = target.radius * 0.55 + size * 0.4 + taps * unit * 7
        let touch: Point = (goal.x + moved.x - u.x * hold, goal.y + moved.y - u.y * hold), inside = smooth(0, 0.6, time) * (1 - back)
        paw(from, (from.x + (touch.x - from.x) * inside, from.y + (touch.y - from.y) * inside), size, coat, seed: target.seed)
    }

    private func paw(_ from: Point, _ end: Point, _ size: Double, _ coat: Coat, seed: Int) {
        let long = hypot(end.x - from.x, end.y - from.y)
        guard long > 1 else { return }
        let u = (x: (end.x - from.x) / long, y: (end.y - from.y) / long), thick = size * 0.78, dark = mix(coat.fur, 0x000000, 0.45)
        /// The arm bends a little, as arms do.
        func at(_ way: Double, _ side: Double = 0) -> Point {
            let bend = sin(way * .pi) * size * 0.7
            return (from.x + u.x * long * way - u.y * (side + bend), from.y + u.y * long * way + u.x * (side + bend))
        }
        let pieces = max(6, Int(long / max(1, size * 0.35)))
        func arm(_ extra: Double, _ color: (Double) -> Color) {
            for piece in 0..<pieces {
                let a = Double(piece) / Double(pieces), b = Double(piece + 1) / Double(pieces)
                line(at(a), at(b), thick * (1.25 - a * 0.25) + extra, color(a), to: thick * (1.25 - b * 0.25) + extra)
            }
        }
        let rim = max(1, size * 0.09), sock = coat.hasSock ? max(0, 1 - size * 2.1 / long) : 2
        arm(rim) { _ in dark }
        disc(end.x, end.y, size + rim, dark)
        for toe in 0..<4 { let place = toe4(end, u, size, toe); disc(place.x, place.y, size * 0.4 + rim, dark) }
        arm(0) { $0 > sock ? 0xf7f3ec : coat.fur }
        if let stripe = coat.stripe {
            // Rings around the arm, closer together and thinner on a mackerel.
            let isThin = coat.pattern == .mackerel, gap = size * (isThin ? 0.62 : 0.95), last = min(long - size * 1.1, sock * long)
            for ring in 0..<Int(max(0, last) / gap) {
                let way = Double(ring) * gap / long, half = thick * (1.25 - way * 0.25)
                line(at(way, -half), at(min(1, way + size * 0.22 / long), half * (ring % 2 == 0 ? 0.35 : 0.75)), size * (isThin ? 0.09 : 0.16), stripe)
            }
        }
        disc(end.x, end.y, size, coat.paw)
        for toe in 0..<4 {
            let place = toe4(end, u, size, toe)
            disc(place.x, place.y, size * 0.4, coat.paw)
            disc(place.x + u.x * size * 0.08, place.y + u.y * size * 0.08, size * 0.19, coat.pads)
        }
        // The big pad is three balls.
        for (along, side, radius) in [(0.02, 0.0, 0.33), (-0.2, 0.26, 0.24), (-0.2, -0.26, 0.24)] { disc(end.x + (u.x * along - u.y * side) * size, end.y + (u.y * along + u.x * side) * size, radius * size, coat.pads) }
        if coat.pattern == .white || coat.hasSock { disc(end.x - u.x * size * 0.6 - u.y * size * 0.5, end.y - u.y * size * 0.6 + u.x * size * 0.5, size * 0.2, 0xffffff, 0.6) }
    }

    private func toe4(_ end: Point, _ u: (x: Double, y: Double), _ size: Double, _ toe: Int) -> Point {
        let angle = (Double(toe) - 1.5) * 0.52
        return (end.x + (u.x * cos(angle) - u.y * sin(angle)) * size * 0.95, end.y + (u.y * cos(angle) + u.x * sin(angle)) * size * 0.95)
    }
}

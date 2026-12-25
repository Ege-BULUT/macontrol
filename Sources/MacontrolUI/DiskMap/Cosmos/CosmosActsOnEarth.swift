import Foundation

/// The acts for a box, a room, a building and everything from a neighbourhood to a continent.
nonisolated extension CosmosStage {
    // MARK: A box: the hydraulic press

    func press(_ target: CosmosFall.Target, _ time: Double, _ picture: CosmosPicture) {
        let top = Double(target.y.lowerBound), floor = Double(target.y.upperBound) + 1, left = Double(target.x.lowerBound), right = Double(target.x.upperBound) + 1
        let thin = max(1, unit * 0.8), pressed = smooth(0.45, 1.05, time)
        // Down to the box, a breath, then through it, then up again.
        var plate = -unit * 14 + (top + unit * 14) * pow(min(1, time / 0.38), 2)
        plate += (floor - thin - top) * pressed
        let shake = pressed > 0 && pressed < 1 ? (random(Int(time * 40), target.seed) - 0.5) * unit : 0
        let isFlat = time > 1.05, up = smooth(1.2, 1.65, time)
        if !isFlat {
            let left = max(thin, floor - max(top, plate)), squash = left / target.height
            draw(target, of: picture, x: shake, y: (floor - left / 2) - target.centerY, scaleX: 1 + (1 - squash) * 0.14, scaleY: squash)
        } else {
            rect(left - unit * 2, floor - thin, right + unit * 2, floor, 0x3a3128, 1 - up)
        }
        let y = plate - up * (plate + unit * 16), over = unit * 2.5, thick = unit * 6, middle = target.centerX, rod = min(target.width * 0.2, unit * 5)
        // Two cylinders in each other, shining on the left.
        for (half, low, color) in [(rod * 1.5, y - thick - unit * 14, 0x59616f as Color), (rod, y - thick, 0xaeb7c4)] {
            rect(middle - half, 0, middle + half, low, color)
            rect(middle - half * 0.6, 0, middle - half * 0.25, low, mix(color, 0xffffff, 0.45))
            rect(middle + half * 0.6, 0, middle + half, low, mix(color, 0, 0.35))
        }
        rect(left - over, y - thick, right + over, y, 0x454c58)
        rect(left - over, y - thick, right + over, y - thick + max(1, unit), 0x7d8696)
        // Yellow and black, so everyone knows.
        let stripe = max(2, unit * 3)
        for row in span(y - max(1, unit * 2.2), y, height) {
            for column in span(left - over, right + over, width) { dot(column, row, (Double(column + row) / stripe).truncatingRemainder(dividingBy: 2) < 1 ? 0xf2c230 : 0x1d1d20) }
        }
        dust(middle, floor, target.width * 0.6 + unit * 4, (time - 0.9) / 0.75, 0xb9a688, seed: target.seed, count: 12)
        debris(middle, floor - unit * 2, unit * 38, time - 0.95, [picture.colors[target.y.lowerBound * width + target.x.lowerBound], 0xd9b45a, 0x8a6a48], seed: target.seed, floor: floor)
    }

    // MARK: A room: the movers

    func movers(_ target: CosmosFall.Target, _ time: Double, _ picture: CosmosPicture) {
        let left = Double(target.x.lowerBound), right = Double(target.x.upperBound) + 1, top = Double(target.y.lowerBound), floor = Double(target.y.upperBound) + 1
        let falling = smooth(3.15, 3.95, time)
        let wall = mix(picture.colors[min(target.y.lowerBound + 1, target.y.upperBound) * width + min(target.x.lowerBound + 1, target.x.upperBound)], 0x6e6457, 0.3)
        let doorSide = target.centerX < Double(width) / 2 ? 1.0 : -1.0, door = doorSide > 0 ? left : right
        let tall = min(max(target.height * 0.62, 3), unit * 17, target.height * 0.95)

        // What stands in the room, cut into pieces: each mover comes twice and takes one along.
        let crew = Int(Pixel.clamp((target.width / max(tall * 0.8, 1)).rounded(), 3, 7)), pieces = crew * 2
        func arrival(_ piece: Int) -> Double { 0.35 + Double(piece / crew) * 1.3 + Double(piece % crew) * 0.1 }
        /// Seconds from the door to the piece, and the same back.
        let walk = 0.55
        func place(_ piece: Int) -> Double { door + doorSide * target.width * (Double((piece * 11 + 2) % pieces) + 0.5) / Double(pieces) }
        let taken = (0..<pieces).map { time > arrival($0) + walk }

        if falling <= 0 {
            draw(target, of: picture) { [self] x, y, color in
                let along = doorSide > 0 ? Double(x) + 0.5 - left : right - Double(x) - 0.5, slot = min(pieces - 1, Int(along / target.width * Double(pieces)))
                let piece = (0..<pieces).first { ($0 * 11 + 2) % pieces == slot } ?? slot
                guard taken[piece] else { return color }
                return Double(y) >= floor - max(1, unit) ? mix(wall, 0x2a1d14, 0.55) : mix(wall, 0, Double(y - target.y.lowerBound) / target.height * 0.18)
            }
        }
        // The door opens to a bright hallway.
        let open = smooth(0, 0.25, time) * (1 - smooth(2.95, 3.15, time)), wide = max(1, tall * 0.42) * open
        if open > 0 {
            rect(doorSide > 0 ? left : right - wide, floor - tall * 1.12, doorSide > 0 ? left + wide : right, floor, 0xffe2a6)
            rect(doorSide > 0 ? left + wide : right - wide - max(1, unit * 0.6), floor - tall * 1.12, doorSide > 0 ? left + wide + max(1, unit * 0.6) : right - wide, floor, 0x6b4a30)
        }
        for piece in 0..<pieces {
            let time = time - arrival(piece), goal = place(piece)
            guard time > 0, time < walk * 2 + 0.12 else { continue }
            let isBack = time > walk + 0.12, way = isBack ? 1 - (time - walk - 0.12) / walk : min(1, time / walk)
            let x = door + (goal - door) * way
            if isBack { load(target, of: picture, piece: goal, share: target.width / Double(pieces), x: x, y: floor - tall * 1.02, size: tall * 0.5) }
            mover(x: x, floor: floor, tall: tall, step: time * 15 + Double(piece), carries: isBack, isWalking: way < 1, suit: [0x2f6fb5, 0xd0702a, 0x3b8a5a][piece % 3], seed: target.seed + piece)
        }
        guard falling > 0 else { return }

        // The walls fall in: bricks drop from the edge towards the middle, and the dark behind them stays.
        let brick = max(2, unit * 3)
        for row in 0..<Int((target.height / brick).rounded(.up)) {
            for column in 0..<Int((target.width / brick).rounded(.up)) {
                let x = left + Double(column) * brick, y = top + Double(row) * brick
                let edge = min(x - left, right - x - brick, y - top) / max(target.radius, 1), late = Pixel.clamp(edge, 0, 1) * 0.35 + random(column, row, target.seed) * 0.15
                let way = Pixel.clamp((falling - late) / 0.5, 0, 1)
                guard way < 1 else { continue }
                let inX = x + (target.centerX - x) * way * 0.6, inY = min(floor - brick, y + (floor - y) * way * way), color = mix(wall, row % 2 == column % 2 ? 0x3b2f26 : 0xd0c2ae, 0.22)
                rect(max(left, inX), inY, min(right, inX + brick - (brick > 3 ? 1 : 0)), min(floor, inY + brick - (brick > 3 ? 1 : 0)), color, 1 - way * 0.4)
            }
        }
        dust(target.centerX, floor, target.width * 0.45, falling, 0xa89c8a, seed: target.seed, count: 18)
    }

    /// A piece of the room on someone's shoulders.
    private func load(_ target: CosmosFall.Target, of picture: CosmosPicture, piece: Double, share: Double, x: Double, y: Double, size: Double) {
        let high = min(size * 1.1, target.height * 0.4), wide = min(size * 1.5, max(share, size)), floor = Double(target.y.upperBound) - max(1, unit)
        for row in span(y - high, y, height) {
            for column in span(x - wide / 2, x + wide / 2, width) {
                let fromX = Int(piece + (Double(column) + 0.5 - x) * share / wide), fromY = Int(floor - (y - Double(row) - 0.5) * 1.3)
                guard target.x.contains(fromX), target.y.contains(fromY) else { continue }
                dot(column, row, picture.colors[fromY * width + fromX])
            }
        }
        rect(x - wide / 2, y - max(1, unit * 0.5), x + wide / 2, y, 0x7a5232)
    }

    private func mover(x: Double, floor: Double, tall: Double, step: Double, carries: Bool, isWalking: Bool, suit: Color, seed: Int) {
        let head = tall * 0.13, hip = floor - tall * 0.42, neck = floor - tall * 0.74 - (isWalking ? abs(sin(step)) * tall * 0.04 : 0), thick = tall * 0.075, swing = isWalking ? sin(step) * tall * 0.2 : tall * 0.06
        let skin: Color = [0xf0c8a0, 0xc68e62, 0x8a5a3c][abs(seed) % 3]
        line((x, hip), (x + swing, floor - thick), thick, 0x26354a)
        line((x, hip), (x - swing, floor - thick), thick, 0x1d2a3c)
        line((x, hip), (x, neck), thick * 1.7, suit)
        for side in [-1.0, 1] {
            line((x + side * thick, neck + thick), carries ? (x + side * tall * 0.2, neck - tall * 0.26) : (x + side * tall * 0.14 - swing * side * 0.5, hip), thick * 0.8, mix(suit, 0xffffff, 0.15))
        }
        disc(x, neck - head * 1.1, head, skin)
        rect(x - head, neck - head * 2.3, x + head, neck - head * 1.4, mix(suit, 0, 0.2))
    }

    // MARK: A building: the wreckers and the vacuum cleaner

    func wreckers(_ target: CosmosFall.Target, _ time: Double, _ picture: CosmosPicture) {
        let ground = Double(target.y.upperBound) + 1, left = Double(target.x.lowerBound), right = Double(target.x.upperBound) + 1, top = Double(target.y.lowerBound)
        // The crane stands where there is more room.
        let side = target.centerX < Double(width) / 2 ? 1.0 : -1.0, wall = side > 0 ? right : left, far = side > 0 ? left : right
        let hits = [1.35, 2.15, 2.95], falling = Pixel.clamp((time - 3.15) / 0.75, 0, 1), sunk = falling * falling
        let heap = min(target.height * 0.22, unit * 15), cleaning = smooth(4.55, 5.45, time)
        let colors: [Color] = [picture.colors[Int(target.centerY) * width + Int(target.centerX)], 0x8c8478, 0x5c564e, 0xb4a894]

        if falling < 1 {
            let bites = hits.indices.map { hit in (x: wall - side * target.width * (0.1 + 0.16 * Double(hit)), y: top + target.height * (0.2 + 0.24 * Double(hit)), radius: min(target.width * 0.36, unit * 13) + unit * 2) }
            let hit = hits.last { $0 <= time }, shake = hit.map { max(0, 1 - (time - $0) / 0.3) * sin(time * 70) * unit * 1.1 } ?? 0
            let lean = falling > 0 ? (random(Int(time * 30), target.seed) - 0.5) * unit * 1.6 : 0
            draw(target, of: picture, x: shake + lean, y: sunk * target.height) { [self] x, y, color in
                guard Double(y) + sunk * target.height < ground else { return nil }
                for (index, bite) in bites.enumerated() where time >= hits[index] {
                    let away = hypot(Double(x) - bite.x, Double(y) - bite.y) / bite.radius + (random(x / 2, y / 2, target.seed) - 0.5) * 0.35
                    if away < 0.8 { return nil }
                    if away < 1 { return mix(color, 0x1a1512, 0.65) }
                }
                // The columns at the foot, being cut.
                if time > 1.4, Double(y) > ground - unit * 5, (Double(x) - left) / target.width < smooth(1.4, 3.1, time), Int(Double(x) / max(2, unit * 2)) % 3 != 0 { return 0x17120f }
                return color
            }
            for (index, bite) in bites.enumerated() {
                debris(bite.x, bite.y, unit * 34, time - hits[index], colors, seed: target.seed + index, count: 18, floor: ground)
                dust(bite.x, bite.y, bite.radius, (time - hits[index]) / 0.8, 0xb0a594, seed: target.seed + index, count: 9)
            }
        }
        // What is left lies there until it is vacuumed.
        if falling > 0, cleaning < 1 {
            let high = heap * smooth(0.3, 1, falling) * (1 - cleaning), half = target.width * 0.62 * (1 - cleaning * 0.7)
            for column in span(target.centerX - half, target.centerX + half, width) {
                let away = (Double(column) + 0.5 - target.centerX) / half, up = high * (1 - away * away) * (0.75 + random(column / 2, target.seed) * 0.4)
                for row in span(ground - up, ground, height) { dot(column, row, mix(colors[Int(random(column / 2, row / 2, target.seed) * 4)], 0x15110e, 0.25 + random(column, row) * 0.2)) }
            }
        }
        if falling > 0 {
            dust(target.centerX, ground, target.width * 0.75 + unit * 6, (time - 3.2) / 1.5, 0xa99f90, seed: target.seed, count: 40)
            dust(target.centerX, ground - target.height * 0.25, target.width * 0.5 + unit * 4, (time - 3.3) / 1.2, 0xc2b8a8, seed: target.seed + 9, count: 24)
        }

        // In from the side, out again when it is done.
        let away = (1 - smooth(0, 0.85, time)) + smooth(3.7, 4.5, time), outside = side > 0 ? Double(width) - wall + unit * 30 : wall + unit * 30
        if away < 1 {
            let crane = wall + side * (unit * 24 + away * outside)
            wreckingCrane(x: crane, ground: ground, side: side, tip: (wall + side * (unit * 11) + side * away * outside, min(top - unit * 8, ground - unit * 34)), wall: wall + side * away * outside, height: target.height, time: time, hits: hits)
            let digger = far - side * (unit * 9 + away * (side > 0 ? far + unit * 24 : Double(width) - far + unit * 24)) + side * smooth(1.4, 3.1, time) * target.width * 0.35
            cutter(x: digger, ground: ground, side: side, isCutting: time > 1.4 && time < 3.1, time: time, seed: target.seed)
        }
        if time > 4.05 { vacuum(x: target.centerX, ground: ground, wide: target.width * 0.55 + unit * 5, time: time - 4.05, colors: colors, seed: target.seed) }
    }

    private func tracks(_ x: Double, _ ground: Double, _ half: Double, _ step: Double) {
        let radius = unit * 1.8
        line((x - half, ground - radius), (x + half, ground - radius), radius, 0x22252b)
        for wheel in 0..<4 { disc(x - half + half * 2 * Double(wheel) / 3, ground - radius, radius * 0.55, 0x5a606b) }
        _ = step
    }

    private func wreckingCrane(x: Double, ground: Double, side: Double, tip: Point, wall: Double, height: Double, time: Double, hits: [Double]) {
        let yellow: Color = 0xf0b429, cab = ground - unit * 4
        tracks(x, ground, unit * 6, time)
        // The boom: two rails with struts.
        let foot: Point = (x - side * unit * 3, cab - unit * 5)
        for shift in [-1.0, 1] { line((foot.x + shift * unit * 1.2, foot.y), (tip.x + shift * unit * 0.5, tip.y), max(0.5, unit * 0.45), yellow) }
        for step in 0..<9 {
            let a = Double(step) / 9, b = Double(step + 1) / 9, turn = step % 2 == 0 ? 1.0 : -1.0
            line((foot.x + (tip.x - foot.x) * a + turn * unit * 1.1 * (1 - a), foot.y + (tip.y - foot.y) * a), (foot.x + (tip.x - foot.x) * b - turn * unit * 1.1 * (1 - b), foot.y + (tip.y - foot.y) * b), max(0.4, unit * 0.28), mix(yellow, 0, 0.25))
        }
        rect(x - unit * 7, cab - unit * 7, x + unit * 7, cab, yellow)
        rect(x - unit * 7, cab - unit * 1.4, x + unit * 7, cab, 0x3a3d44)
        rect(x - side * unit * 1.5 - unit * 2.5, cab - unit * 11, x - side * unit * 1.5 + unit * 2.5, cab - unit * 5, 0x9fd8f0)
        line((x + side * unit * 6, cab - unit * 7), tip, max(0.4, unit * 0.25), 0x50555f)

        // The ball swings back after each hit and is at the wall at the next.
        let next = hits.firstIndex { $0 > time } ?? hits.count, last = next > 0 ? hits[next - 1] : 0.5, to = next < hits.count ? hits[next] : last + 1.2
        let way = Pixel.clamp((time - last) / (to - last), 0, 1), out = sin(.pi * way) * (next < hits.count ? 1 : max(0, 1 - way))
        let aim = min(next, hits.count - 1), low = ground - height * (0.8 - 0.24 * Double(aim)), radius = unit * 4.2
        let ball: Point = (wall + side * (radius * 0.4 + out * unit * 22) - side * (next == 0 ? 0 : min(1, 6 * (1 - way)) * unit * 0.5), max(tip.y + unit * 8, low - out * unit * 7))
        let hanging: Point = next == 0 && time < 0.85 ? (tip.x + side * unit * 4, max(tip.y + unit * 8, low)) : ball
        line(tip, hanging, max(0.5, unit * 0.35), 0x2b2e35)
        disc(hanging.x, hanging.y, radius, 0x2c3037)
        disc(hanging.x - radius * 0.3, hanging.y - radius * 0.35, radius * 0.4, 0x6c7480)
    }

    /// An excavator with a saw instead of a bucket.
    private func cutter(x: Double, ground: Double, side: Double, isCutting: Bool, time: Double, seed: Int) {
        let orange: Color = 0xe2702a, cab = ground - unit * 4
        tracks(x, ground, unit * 4.5, time)
        rect(x - unit * 5, cab - unit * 4.5, x + unit * 5, cab, orange)
        rect(x - unit * 2, cab - unit * 9, x + unit * 3, cab - unit * 3.5, 0x9fd8f0)
        let elbow: Point = (x + side * unit * 9, cab - unit * 11), saw: Point = (x + side * unit * 14, ground - unit * 4 + (isCutting ? sin(time * 9) * unit : 0))
        line((x + side * unit * 4, cab - unit * 4), elbow, unit * 1.1, orange)
        line(elbow, saw, unit * 0.9, mix(orange, 0, 0.2))
        disc(saw.x, saw.y, unit * 3, 0xc4ccd6)
        for tooth in 0..<8 {
            let angle = Double(tooth) * .pi / 4 + time * 25
            disc(saw.x + cos(angle) * unit * 3, saw.y + sin(angle) * unit * 3, unit * 0.6, 0x8b939e)
        }
        disc(saw.x, saw.y, unit * 0.9, 0x3a3d44)
        guard isCutting else { return }
        glow(saw.x + side * unit * 3, saw.y, unit * 5, 0xffb84a, 0.8)
        for spark in 0..<14 {
            let age = (time * 3 + random(seed, spark)).truncatingRemainder(dividingBy: 1), wave = Int(time * 3 + random(seed, spark))
            let angle = (random(spark, wave, 3) - 0.3) * 1.9, reach = unit * 17 * age
            disc(saw.x - side * cos(angle) * reach, saw.y - sin(angle) * reach + age * age * unit * 9, unit * 0.45, spark % 2 == 0 ? 0xfff0b0 : 0xffa030, 1 - age)
        }
    }

    private func vacuum(x: Double, ground: Double, wide: Double, time: Double, colors: [Color], seed: Int) {
        let down = smooth(0, 0.5, time) * (1 - smooth(1.45, 1.95, time)), sway = sin(time * 7) * unit * 3 * (time > 0.5 && time < 1.45 ? 1 : 0)
        let mouth = -unit * 12 + (ground - unit * 7 + unit * 12) * down, x = x + sway, neck = max(unit * 3.5, wide * 0.2), high = unit * 9
        // Air that pulls everything up.
        if time > 0.35, time < 1.5 {
            for piece in 0..<54 {
                let age = (time * 2.4 + random(seed, piece)).truncatingRemainder(dividingBy: 1), from = (random(seed, piece, 2) * 2 - 1) * wide * 1.5
                let pull = age * age, y = ground - (ground - mouth) * pull - random(seed, piece, 4) * unit * 3 * (1 - age)
                disc(x + from * (1 - pull) + sin(age * 9 + Double(piece)) * unit, y, unit * (0.5 + random(seed, piece, 3) * 0.8), colors[piece % colors.count], min(1, age * 5))
            }
        }
        // The hose, ring by ring, up out of the picture.
        let ring = max(2, unit * 2.4)
        for row in span(0, mouth - high, height) {
            let up = mouth - high - Double(row), bend = sin(up / (unit * 26) + time * 1.5) * min(up * 0.08, unit * 5), isDark = Int(up / ring) % 2 == 0
            for column in span(x + bend - neck, x + bend + neck, width) {
                let across = (Double(column) + 0.5 - x - bend) / neck
                dot(column, row, mix(isDark ? 0x4d5462 : 0x79828f, across < 0 ? 0xffffff : 0x000000, abs(across + 0.35) * (across < 0 ? 0.12 : 0.4)))
            }
        }
        polygon([(x - neck, mouth - high), (x + neck, mouth - high), (x + wide, mouth - unit * 2), (x + wide, mouth), (x - wide, mouth), (x - wide, mouth - unit * 2)], 0xc8453b)
        polygon([(x - neck * 0.7, mouth - high), (x - neck * 0.2, mouth - high), (x - wide * 0.45, mouth - unit * 2), (x - wide * 0.8, mouth - unit * 2)], 0xe88074)
        rect(x - wide, mouth - max(1, unit * 1.4), x + wide, mouth, 0x23262d)
        rect(x - neck * 1.15, mouth - high - unit * 1.5, x + neck * 1.15, mouth - high + unit * 0.5, 0x23262d)
    }

    // MARK: A neighbourhood, a city, a country, a continent: the laser

    func laser(_ target: CosmosFall.Target, _ time: Double, _ picture: CosmosPicture) {
        let goal: Point = (target.centerX, target.centerY), base: Point = (Double(width) * (goal.x < Double(width) / 2 ? 0.66 : 0.34), Double(height) + unit * 12)
        let hit = 3.1, size = max(unit * 14, min(target.radius * 1.25, unit * 30, goal.y / 1.95))
        // The place glows where the beam arrives, then burns, and what is left is a crater that goes with the smoke.
        let heat = smooth(2.85, hit + 0.2, time), burned = smooth(hit + 0.1, hit + 0.8, time), gone = smooth(4.3, 5.4, time)
        if gone < 1 {
            draw(target, of: picture) { [self] x, y, color in
                let index = y * width + x, away = hypot(Double(x) - goal.x, Double(y) - goal.y) / max(target.radius, 1)
                let hot = Pixel.clamp(heat * 1.7 - away, 0, 1), ash = mix(0x1b1512, 0x5a2414, random(x, y, target.seed) * (1 - gone))
                return mix(mix(mix(color, 0xff6a30, hot * 0.75), ash, Pixel.clamp(burned * 2.2 - away, 0, 1) * 0.9), pixels[index], gone)
            }
        }
        if time < hit { reticle(goal, target.radius * 1.05 + unit * 3, time) }

        let out = smooth(0, 0.7, time) * (1 - smooth(4.6, 5.3, time)), reach = 0.46
        let tip: Point = (base.x + (goal.x - base.x) * reach * out, base.y + (goal.y - base.y) * reach * out)
        let charge = smooth(0.7, 2.05, time), fire = Pixel.clamp((time - 2.05) / 1, 0, 1), dying = smooth(hit + 0.35, hit + 0.75, time)
        if fire > 0, dying < 1 {
            // Farther away it is thinner; the head takes a second to get there.
            let way = fire * fire * (3 - 2 * fire), head: Point = (tip.x + (goal.x - tip.x) * way, tip.y + (goal.y - tip.y) * way), beat = 1 + sin(time * 60) * 0.12
            let thick = unit * 2.6 * beat * (1 - dying), end = thick * (1 - 0.6 * way)
            line(tip, head, thick * 2, 0xff2a1c, 0.35, to: end * 2)
            line(tip, head, thick, 0xff5040, 0.9, to: end)
            line(tip, head, thick * 0.45, 0xfff0ea, 1, to: end * 0.45)
            glow(head.x, head.y, unit * 9, 0xff5a40, 0.9)
        }
        if out > 0 { gun(base, tip, charge: charge * (1 - dying), time: time) }
        if charge > 0, dying < 1 {
            // Sparks gather at the tip until it is full.
            if time < 2.2 {
                for spark in 0..<34 {
                    let age = (time * 1.5 + random(target.seed, spark)).truncatingRemainder(dividingBy: 1), angle = random(target.seed, spark, 2) * 2 * .pi + age * 2, reach = unit * 20 * (1 - age) * (0.5 + random(spark, 5) * 0.5)
                    disc(tip.x + cos(angle) * reach, tip.y + sin(angle) * reach, unit * 0.55, 0xff8a70, age * charge)
                }
            }
            glow(tip.x, tip.y, unit * (5 + 9 * charge), 0xff3020, charge * (1 - dying))
            disc(tip.x, tip.y, unit * 3 * charge * (1 - dying) * (1 + sin(time * 45) * 0.08), 0xffd8cc)
        }
        mushroom(goal, size, time - hit, seed: target.seed)
    }

    private func reticle(_ goal: Point, _ radius: Double, _ time: Double) {
        let radius = radius * (1 + 1.6 * (1 - smooth(0.2, 1, time))), share = smooth(0.1, 0.5, time) * 0.85, steps = max(24, Int(radius * 6))
        for step in 0..<steps where step * 12 / steps % 3 != 0 {
            let angle = Double(step) / Double(steps) * 2 * .pi + time * 0.8
            dot(Int(goal.x + cos(angle) * radius), Int(goal.y + sin(angle) * radius), 0xff5a4a, share)
        }
        for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)] {
            line((goal.x + dx * radius * 0.8, goal.y + dy * radius * 0.8), (goal.x + dx * radius * 1.2, goal.y + dy * radius * 1.2), 0.5, 0xff5a4a, share)
        }
    }

    /// The ship's gun, seen from its cockpit: wide here, narrow over there.
    private func gun(_ base: Point, _ tip: Point, charge: Double, time: Double) {
        let far = hypot(tip.x - base.x, tip.y - base.y)
        guard far > 1 else { return }
        let u = (x: (tip.x - base.x) / far, y: (tip.y - base.y) / far)
        func at(_ way: Double, _ side: Double) -> Point { (base.x + u.x * far * way - u.y * side, base.y + u.y * far * way + u.x * side) }
        for (from, to, near, end, color) in [(0.0, 0.5, 13.0, 9.0, 0x4b5260 as Color), (0.42, 0.8, 7.0, 5.0, 0x6a7382), (0.74, 1, 4.2, 3.2, 0x8a94a4)] {
            polygon([at(from, -near * unit), at(to, -end * unit), at(to, end * unit), at(from, near * unit)], color)
            polygon([at(from, -near * unit * 0.7), at(to, -end * unit * 0.7), at(to, -end * unit * 0.3), at(from, -near * unit * 0.3)], mix(color, 0xffffff, 0.3))
            polygon([at(from, near * unit * 0.6), at(to, end * unit * 0.6), at(to, end * unit), at(from, near * unit)], mix(color, 0, 0.4))
            polygon([at(to - 0.03, -end * unit * 1.15), at(to, -end * unit * 1.15), at(to, end * unit * 1.15), at(to - 0.03, end * unit * 1.15)], 0x2a2f39)
        }
        // Lamps light up one after the other while it charges.
        for lamp in 0..<6 {
            let place = at(0.12 + Double(lamp) * 0.12, 0), isOn = charge * 6 > Double(lamp)
            disc(place.x, place.y, unit * (1.5 - Double(lamp) * 0.15), isOn ? 0xff4a38 : 0x2a1a1c)
        }
    }

    private func mushroom(_ goal: Point, _ size: Double, _ time: Double, seed: Int) {
        guard time > 0 else { return }
        let fade = 1 - smooth(1.55, 2.4, time), grown = 1 - pow(1 - min(1, time / 1.5), 2.4), cool = smooth(0.15, 1.5, time)
        // One soft flash. Nothing here flickers.
        glow(goal.x, goal.y, size * 3.4, 0xfff2d8, 1.5 * (1 - smooth(0, 0.7, time)))
        // The wave runs over the ground.
        for ring in 0..<2 {
            let reach = size * (0.3 + grown * (1.7 + Double(ring) * 0.35)), steps = Int(max(30, reach * 7))
            for step in 0..<steps {
                let angle = Double(step) / Double(steps) * 2 * .pi
                disc(goal.x + cos(angle) * reach, goal.y + sin(angle) * reach * 0.3, unit * 0.9 * (1 - grown * 0.6), 0xe8d2b4, 0.55 * (1 - smooth(0.4, 1.3, time)))
            }
        }
        let foot = goal.y + size * 0.1, head = goal.y - size * 1.35 * grown
        func puff(_ x: Double, _ y: Double, _ radius: Double, _ index: Int, _ heat: Double) {
            let smoke = mix(0x55473f, 0x9c8a7a, random(seed, index, 1)), fireball = mix(0xffe08a, 0xff6a22, random(seed, index, 2))
            let color = mix(fireball, smoke, Pixel.clamp(cool * 1.5 - heat, 0, 1))
            disc(x, y, radius, mix(color, 0x1a1210, 0.3), 0.9 * fade)
            disc(x - radius * 0.18, y - radius * 0.2, radius * 0.78, color, 0.9 * fade)
        }
        for index in 0..<10 {
            let side = Double(index) / 9 * 2 - 1
            puff(goal.x + side * size * 0.85 * grown, foot - size * 0.06, size * 0.2 * grown, index, 0)
        }
        for index in 0..<9 {
            let way = Double(index) / 8, thin = 0.2 + 0.1 * pow(way * 2 - 1, 2)
            puff(goal.x + sin(way * 7 + time * 2) * size * 0.04, foot + (head - foot) * way, size * thin * min(1, grown * 1.4), index + 20, way * 0.4)
        }
        // The cap rolls: its balls go up in the middle and down at the rim.
        for index in 0..<24 {
            let angle = Double(index) / 24 * 2 * .pi + time * 0.9, depth = sin(angle * 2 + Double(index)), wide = size * 0.72 * grown
            puff(goal.x + cos(angle) * wide, head + sin(angle) * wide * 0.36 + depth * unit, size * (0.24 + random(seed, index, 8) * 0.1) * grown, index + 40, 0.15 + 0.3 * random(seed, index, 9))
        }
        for index in 0..<7 { puff(goal.x + (Double(index) / 6 * 2 - 1) * size * 0.45 * grown, head - size * 0.16 * grown, size * 0.33 * grown, index + 70, 0.5) }
    }
}

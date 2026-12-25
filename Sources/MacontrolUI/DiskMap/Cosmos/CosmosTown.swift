import Foundation

/// City and neighbourhood, and the buildings in them.
nonisolated extension CosmosPainter {
    /// What a file is, which picks its building and its furniture.
    enum Kind: Sendable {
        case video, image, archive, audio, data, text, code, other

        init(_ name: String) {
            self = switch name.lowercased().split(separator: ".").last.map(String.init) ?? "" {
            case "mov", "mp4", "mkv", "avi", "m4v", "fcpbundle", "webm": .video
            case "photoslibrary", "png", "jpg", "jpeg", "heic", "gif", "raw", "psd", "tiff": .image
            case "zip", "xip", "dmg", "iso", "gz", "tar", "tgz", "pkg", "7z", "rar", "xz", "ipsw": .archive
            case "mp3", "wav", "aif", "aiff", "flac", "m4a", "logicx", "band": .audio
            case "db", "sqlite", "sqlite3", "vpk", "bin", "dat", "img", "data", "pack", "safetensors", "gguf": .data
            case "pdf", "doc", "docx", "txt", "md", "pages", "key", "numbers", "xls", "xlsx": .text
            case "app", "exe", "dylib", "so", "a", "o", "js", "node", "wasm": .code
            default: .other
            }
        }
    }

    private enum Roof { case gable, hip, flat, mast, tank, steps, garden, spire, helipad, sign, dome, arch, tanks }
    private enum Base { case door, shop, arcade, glass, marquee, columns, gate }

    /// A building is a roof, a pattern of windows and a ground floor, so few pieces give many buildings.
    private struct Design { let roof: Roof, windows: Int, base: Base, wall: Color }

    private static let designs: [Kind: Design] = [
        .video: Design(roof: .sign, windows: 4, base: .marquee, wall: 0x8c3f46),
        .image: Design(roof: .gable, windows: 5, base: .columns, wall: 0xa59a86),
        .archive: Design(roof: .arch, windows: 6, base: .gate, wall: 0x7a6a50),
        .audio: Design(roof: .dome, windows: 1, base: .arcade, wall: 0x6b5a86),
        .data: Design(roof: .tanks, windows: 6, base: .gate, wall: 0x5f7484),
        .text: Design(roof: .gable, windows: 1, base: .columns, wall: 0x8a7c66),
        .code: Design(roof: .mast, windows: 2, base: .glass, wall: 0x3b6a8c),
    ]
    private static let walls: [Color] = [0x3a5f97, 0x2f7480, 0x86604a, 0x456f63, 0x50629a, 0x6d7686, 0x9a5a48, 0x7b7a56, 0x5a5a78, 0x3f7a68]
    private static let glow: [Color] = [0xffd98a, 0xffcb6b, 0xffeebd]
    private static let dusk: [Color] = [0x0a1122, 0x0d182e, 0x12233f, 0x1b3250, 0x33455c, 0x5d4f55, 0x7d5548]
    /// How much wider than its circle in the city a neighbourhood is.
    private static var blockReach: Double { 2.12 }

    func wall(_ seed: Int) -> Color { Self.walls[seed % 10] }

    // MARK: Street furniture

    /// Evening sky with a skyline and the moon, down to the ground line.
    func drawDusk(ground: Int, seed: Int, hasMoon: Bool = true) {
        let high = Double(ground)
        for y in 0..<ground {
            let sky = Pixel.ramp(Self.dusk, pow(Double(y) / high, 1.35))
            for x in 0..<width {
                let isStar = Double(y) < high * 0.7 && random(x, y, seed) < 0.009
                colors[y * width + x] = isStar ? mix(sky, 0xffffff, 0.2 + random(y, x) * 0.6) : sky
            }
        }
        var x = 0, index = 0
        while x < width {
            let across = 4 + floor(random(index, 91, seed) * 9), up = whole(high * (0.08 + pow(random(index, 17, seed), 2) * 0.36))
            let color = mix(0x14223b, Pixel.ramp(Self.dusk, pow(1 - Double(up) / high, 1.35)), 0.2)
            for a in x..<min(width, x + across) {
                for b in max(0, ground - up)..<ground {
                    let isLit = b % 4 == 0 && a > x && a < x + across - 1 && random(a, b, seed) < 0.13
                    colors[b * width + a] = isLit ? 0x5f5a4c : color
                }
            }
            x += across + (random(index, 5, seed) < 0.25 ? 2 : 0)
            index += 1
        }
        if hasMoon {
            let radius = max(4, high * 0.12), moonX = Double(width) - radius * 2.2, moonY = radius * 1.9
            for y in span(moonY, radius, ground) {
                for x in span(moonX, radius, width) {
                    let distance = hypot(Double(x) - moonX, Double(y) - moonY) / radius
                    guard distance <= 1 else { continue }
                    let face = mix(0xffe9b8, 0xd8bd86, clamp((clouds(Double(x) / 4, Double(y) / 4, seed) - 0.45) * 3, 0, 1))
                    colors[y * width + x] = mix(colors[y * width + x], face, distance > 0.9 ? 0.6 : 1)
                }
            }
        }
        for y in ground..<height { for x in 0..<width { colors[y * width + x] = y == ground ? 0x5b6a84 : y == ground + 1 ? 0x232f45 : 0x0c1424 } }
    }

    func drawTree(_ x: Int, _ ground: Int, seed: Int) {
        let high = 2 + floor(random(seed, x) * 3), color = [0x2f6b4a, 0x3d7d4f, 0x2a5c55][floor(random(x, seed) * 3)] as Color
        dot(x, ground - 1, 0x5a4433)
        for y in 0..<high { for a in -1...1 where y < high - 1 || a == 0 { dot(x + a, ground - 2 - y, a == 1 ? mix(color, 0, 0.25) : color) } }
    }

    func drawLamp(_ x: Int, _ ground: Int) {
        for y in 1...5 { dot(x, ground - y, 0x46526a) }
        dot(x + 1, ground - 5, 0xffe2a0)
        for (a, share) in [(1, 0.35), (2, 0.18), (0, 0.18)] { tint(x + a, ground - 4, 0xffe2a0, share) }
    }

    private func drawCar(_ x: Int, _ ground: Int, _ color: Color) {
        fill(x, ground - 2, 5, 1, color)
        fill(x + 1, ground - 3, 3, 1, mix(color, 0xbfe0ff, 0.5))
        dot(x + 1, ground - 1, 0x101318)
        dot(x + 3, ground - 1, 0x101318)
        dot(x + 5, ground - 2, 0xffe9b0)
    }

    // MARK: Buildings

    /// A building of `across` by `up` pixels standing on `ground`. `floors` are the shares its storeys have of its height,
    /// from the ground up, so the bands outside match the floors inside.
    func drawHouse(_ x: Int, _ across: Int, _ ground: Int, _ up: Int, seed: Int, owner: Int?, kind: Kind? = nil, wall: Color? = nil, floors: [Double] = []) {
        let isSmall = up < 13 && across > 5
        let smallRoofs: [Roof] = [.gable, .gable, .hip, .flat], tallRoofs: [Roof] = [.mast, .tank, .steps, .garden, .spire, .flat, .helipad, .sign]
        let smallBases: [Base] = [.door, .shop, .door], tallBases: [Base] = [.door, .shop, .arcade, .glass, .door]
        let own = kind.flatMap { Self.designs[$0] }
        let design = own ?? Design(
            roof: isSmall ? smallRoofs[floor(random(seed, 21) * 4)] : tallRoofs[floor(random(seed, 21) * 8)], windows: floor(random(seed, 3) * 6),
            base: isSmall ? smallBases[floor(random(seed, 9) * 3)] : tallBases[floor(random(seed, 9) * 5)], wall: self.wall(seed)
        )
        let wall = wall ?? design.wall, end = x + across, top = ground - up
        let side = across > 13 ? 2 : across > 5 ? 1 : 0, dark = mix(wall, 0x050a14, 0.4), ink = mix(wall, 0x050a14, 0.45), bright = mix(wall, 0xffffff, 0.25)
        let isGabled = design.roof == .gable || design.roof == .hip
        var slope = 0
        if isGabled, across > 5, up > 6 { slope = min(floor(Double(up) * 0.45), Int((Double(across) / 2.6).rounded(.up))) }
        if design.roof == .dome || design.roof == .arch, up > 7 { slope = min(floor(Double(up) * 0.4), Int((Double(across) / 3.2).rounded(.up))) }

        let front = top + slope, high = ground - front
        /// The storey at a share of the height.
        func storey(_ share: Double) -> Int {
            var index = 0, sum = 0.0
            while index < floors.count - 1 {
                sum += floors[index]
                guard sum < share else { break }
                index += 1
            }
            return index
        }
        for row in 0..<max(high, 0) {
            for a in 0..<across {
                var color = a >= across - side ? dark : wall
                if row == 0 {
                    color = mix(color, 0xffffff, 0.2)
                } else if a > 0, a < across - side - (across > 4 ? 1 : 0), row < high - 3 {
                    let window: (isGlass: Bool, chance: Double) = switch design.windows {
                    case 0: (a % 2 == 1 && row % 3 == 1, random(seed + a, row))
                    case 1: (a % 3 != 0 && row % 4 != 0 && row % 4 != 3, random(seed + a / 3, row >> 2))
                    case 2: (a % 2 == 1 && row % 6 != 0, random(seed + a, row / 6))
                    case 3: (a % 5 != 0 && (row % 4 == 1 || row % 4 == 2 && across > 12), random(seed + a / 5, row >> 2))
                    case 4: (a % 4 != 0 && (row % 7 == 2 || row % 7 == 3), random(seed + (a >> 2), row / 7))
                    case 5: (row % 5 == 2 && a % 3 == 1, random(seed + a, row) * 0.8)
                    default: (row % 8 == 3 && a % 4 > 1, random((seed + a) >> 2, row) * 1.2)
                    }
                    if window.isGlass {
                        color = window.chance < 0.46 ? Self.glow[floor(window.chance * 97) % 3] : ink
                    } else if design.windows == 1, row % 4 == 3, across > 8, a % 3 != 0 {
                        color = bright
                    }
                }
                if !floors.isEmpty {
                    let here = storey((Double(high - row) - 0.5) / Double(high))
                    if here % 2 == 1 { color = mix(color, 0x0b1322, 0.24) }
                    if high > 7, row > 0, storey((Double(high - row) + 0.5) / Double(high)) != here { color = mix(wall, 0xffffff, 0.34) }
                }
                dot(x + a, front + row, color, owner)
            }
        }
        for row in 0..<slope {
            let way = Double(row + 1) / Double(slope), half = isGabled ? (design.roof == .hip ? 0.45 + 0.55 * way : way) : (1 - (1 - way) * (1 - way)).squareRoot()
            let reach = Double(max(1, whole(Double(across) / 2 * half))), center = Double(x) + Double(across - 1) / 2
            let color: Color = isGabled && own == nil ? [0x9a4a3a, 0x5a4a52, 0x4a5568, 0x8a5a3a][seed % 4] : mix(wall, 0xffffff, isGabled ? 0.12 : 0.1)
            for a in Int((center - reach).rounded(.up))...floor(center + reach) where a >= x && a < end {
                dot(a, top + row, Double(a) > center + reach * 0.45 ? mix(color, 0x050a14, 0.35) : row == 0 ? mix(color, 0xffffff, 0.25) : color, owner)
            }
        }
        drawRoof(design.roof, x, across, top, up, seed: seed, wall: wall, side: side)
        drawBase(design.base, x, across, ground, up, seed: seed, wall: wall, side: side, owner)
    }

    private func drawRoof(_ roof: Roof, _ x: Int, _ across: Int, _ top: Int, _ up: Int, seed: Int, wall: Color, side: Int) {
        let center = x + across / 2, end = x + across, dark = mix(wall, 0x050a14, 0.4), ink = mix(wall, 0x050a14, 0.45), bright = mix(wall, 0xffffff, 0.25)
        switch roof {
        case .mast where across > 4:
            let high = floor(min(7, 3 + Double(up) / 6))
            for y in 1...high { dot(center, top - y, mix(wall, 0xffffff, 0.3)) }
            dot(center, top - high - 1, 0xff6a55)
        case .spire where across > 4:
            for y in 1...6 {
                let reach = floor(Double(6 - y) / 2.4)
                for a in -reach...reach { dot(center + a, top - y, a > 0 ? dark : bright) }
            }
        case .tank where across > 6:
            fill(x + 2, top - 4, 4, 3, 0x7a5a44)
            fill(x + 3, top - 5, 2, 1, 0x5a4436)
            dot(x + 2, top - 1, ink)
            dot(x + 5, top - 1, ink)
        case .steps where across > 7:
            fill(x + 2, top - 2, across - 4 - side, 2, mix(wall, 0xffffff, 0.08))
            fill(x + 4, top - 4, max(1, across - 8 - side), 2, wall)
        case .garden:
            for a in stride(from: 1, to: across - 1, by: 3) { drawTree(x + a, top, seed: seed) }
        case .helipad where across > 8:
            fill(x + 2, top - 1, across - 4, 1, 0x8d97a8)
            dot(x + 2, top - 2, 0xff6a55)
            dot(x + across - 3, top - 2, 0xff6a55)
        case .sign where across > 5:
            fill(x + 1, top - 4, across - 3, 3, 0x1b1420)
            for a in 0..<across - 3 where random(seed, a) < 0.8 { dot(x + 1 + a, top - 3, [0xff8fa8, 0x8fe0ff, 0xffd98a][seed % 3]) }
            dot(x + 2, top - 1, ink)
            dot(x + across - 3, top - 1, ink)
        case .tanks where across > 6:
            for a in stride(from: x + 1, to: end - 4, by: 5) {
                fill(a, top - 5, 4, 5, 0x9aa6b4)
                fill(a + 3, top - 5, 1, 5, 0x5f6b7a)
                fill(a + 1, top - 6, 2, 1, 0xb9c4d0)
            }
        case .dome where across > 5:
            dot(center, top - 1, bright)
            dot(center, top - 2, bright)
        default: break
        }
    }

    private func drawBase(_ base: Base, _ x: Int, _ across: Int, _ ground: Int, _ up: Int, seed: Int, wall: Color, side: Int, _ owner: Int?) {
        let center = x + across / 2, ink = mix(wall, 0x050a14, 0.45), bright = mix(wall, 0xffffff, 0.25), y = ground - 3, door: Color = 0x2a1c16
        guard up > 7, across > 4 else {
            if across > 3 { dot(center, ground - 1, door, owner) }
            return
        }
        let front = 1..<max(1, across - side - 1)
        switch base {
        case .shop:
            for a in front {
                dot(x + a, y - 1, a % 2 == 1 ? 0xe8e2d4 : [0xc2453c, 0x3c7a5c, 0x3f69a8][seed % 3], owner)
                dot(x + a, y, 0xffe2a0, owner)
                dot(x + a, y + 1, 0xffe2a0, owner)
            }
        case .columns:
            for a in front { for row in -1..<3 { dot(x + a, y + row, a % 3 == 1 ? mix(wall, 0xffffff, 0.45) : ink, owner) } }
        case .gate:
            for a in stride(from: 1, to: across - side - 3, by: 5) {
                for row in -1..<3 { for b in 0..<3 { dot(x + a + b, y + row, row % 2 != 0 ? 0x3d4654 : 0x566274, owner) } }
            }
            return
        case .marquee:
            for a in front {
                dot(x + a, y - 2, a % 2 == 1 ? 0xfff0c0 : 0xffb347, owner)
                dot(x + a, y - 1, 0x2a1016, owner)
                dot(x + a, y + 1, 0xffd98a, owner)
            }
        case .arcade:
            for a in front { for row in 0..<3 { dot(x + a, y + row, a % 4 == 0 || a % 4 != 2 && row == 0 ? bright : 0xffd98a, owner) } }
        case .glass:
            for a in front { for row in 0..<3 { dot(x + a, y + row, a % 4 == 0 ? ink : mix(0x9fd8f0, 0xffe9b0, random(seed, a) * 0.6), owner) } }
        case .door: break
        }
        dot(center, ground - 1, door, owner)
        dot(center, ground - 2, door, owner)
    }

    /// A thing that can't be entered: one building on its own, made for what the file is.
    func drawHouse(alone thing: CosmosThing, _ x: Double, _ y: Double, _ radius: Double, owner: Int, most: Double = .infinity) {
        let radius = min(radius, most), across = max(1, whole(radius * 1.5)), up = max(1, whole(radius * 1.35))
        drawHouse(whole(x - Double(across) / 2), across, whole(y + radius * 0.7), up, seed: thing.seed, owner: owner, kind: Kind(thing.name))
    }

    // MARK: Towns

    private func inTown(_ node: Int) -> [Circle] { circles(.town, node) { pack(things(in: node), in: frame, most: 0.46) } }

    /// A town `scale` times as large as the city scene: paved ground, roads, and a neighbourhood for each folder.
    func drawTown(_ x: Double, _ y: Double, _ scale: Double, _ node: Int, owner: Int?) {
        if Double(width) * scale < 5 {
            for (dx, dy, color) in [(0.0, 0.0, 0xffe6ae), (1, 0, 0xffcf7a), (0, -1, 0xd9b27a)] as [(Double, Double, Color)] { dot(x + dx, y + dy, color, owner) }
            return
        }
        let things = things(in: node), isFull = scale == 1
        let places = inTown(node).map { Circle(x: x + ($0.x - middle.x) * scale, y: y + ($0.y - middle.y) * scale, radius: $0.radius) }
        for (index, thing) in things.enumerated() {
            let place = places[index], radius = place.radius * scale * 1.12
            let top = max(0, floor(place.y - radius * 0.55))
            for row in top..<max(top, min(height, floor(place.y + radius * 0.95) + 1)) {
                for column in span(place.x, radius * 1.25, width) {
                    let across = (Double(column) - place.x) / 1.22, down = (Double(row) - place.y - radius * 0.2) / 0.72
                    let distance = hypot(across, down) / radius + (Pixel.noise(Double(column) / 4, Double(row) / 3, thing.seed) - 0.5) * 0.35
                    if distance < 1 { tint(column, row, (column + row * 3) % 7 == 0 ? 0x565c66 : 0x474c57, isFull ? 0.86 : 0.75, owner) }
                }
            }
        }
        for road in roads(inTown(node)) {
            let from = places[road.to], to = places[road.from], first = from.y + from.radius * scale * 0.62, last = to.y + to.radius * scale * 0.62
            for lane in 0..<(isFull ? 3 : 1) {
                let isMiddle = isFull && lane == 1
                stroke(from.x, first + Double(lane), to.x, last + Double(lane), isMiddle ? 0xb9ae86 : 0x30343d, isFull ? 0.95 : 0.8, dash: isMiddle ? 2 : 0)
            }
        }
        for index in things.indices.sorted(by: { (places[$0].y, $0) < (places[$1].y, $1) }) {
            let thing = things[index], place = places[index]
            if thing.isFolder, let block = thing.node {
                drawBlock(place.x, place.y, scale * place.radius * Self.blockReach / Double(width), block, owner: owner ?? index)
            } else {
                drawHouse(alone: thing, place.x, place.y, place.radius * scale * 0.8, owner: owner ?? index)
            }
        }
    }

    func drawCity(_ node: Int) {
        let seed = seed(of: node), ground = mix(climate(aroundCity: node), 0x141b3a, 0.46)
        for y in 0..<height {
            for x in 0..<width {
                let woods = clouds(Double(x) / 9, Double(y) / 6, seed), leaves = clouds(Double(x) / 3, Double(y) / 2.4, seed + 3)
                var color = mix(ground, 0x0f1f24, clamp((0.55 - woods) * 2 + (0.5 - leaves), 0, 0.75))
                if woods > 0.62, leaves > 0.5 { color = random(x, y) < 0.4 ? 0x1d4433 : 0x275640 }
                let river = abs(Double(y) - Double(height) * (0.8 + sin(Double(x) / Double(width) * 5 + Double(seed % 6)) * 0.09))
                if river < 2.2 { color = mix(0x2a6a94, 0xa8d4e4, random(x >> 1, y, seed) < 0.08 ? 0.5 : 0) }
                colors[y * width + x] = color
            }
        }
        drawTown(middle.x, middle.y, 1, node, owner: nil)
        let places = inTown(node)
        for (index, thing) in things(in: node).enumerated() {
            let place = places[index]
            claim(place, index)
            tags.append(.init(thing: index, x: place.x, y: place.y + place.radius * 0.85 + 1, width: place.radius * 2, isCentered: true, hasPlate: true))
            if thing.isFolder { addDoor(index, place.x, place.y, middle.x, middle.y, place.radius * Self.blockReach / Double(width)) }
        }
    }

    // MARK: Streets

    /// The ground line of the neighbourhood scene. The names stand below it.
    private var street: Int { height - line * 4 - 2 }

    /// A name broken after each space, dash, dot and underscore.
    static func words(of name: String, keepingSpaces: Bool = false) -> [String] {
        var words = [""]
        for character in name {
            words[words.count - 1].append(character)
            if " -._".contains(character) { words.append("") }
        }
        return keepingSpaces ? words : words.map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// Where the buildings of a street stand: as wide as their names need, as high as their share, in mixed order.
    private func plots(_ node: Int) -> [Plot] {
        if let known = streets[node] { return known }
        let things = things(in: node), count = things.count
        guard count > 0 else { return [] }
        let most = max(5, (width - 4) / count)
        let needs = things.map { thing in
            let word = Self.words(of: thing.name).map(\.count).max() ?? 0
            return clamp(Double(max(word, 7) * letter + 2), 5, Double(max(most, 14 * letter)))
        }
        let total = needs.reduce(0, +), room = Double(width - 4), squeeze = min(1, room / total), extra = max(0, (room - total) / Double(count))
        let widths = needs.map { max(4, floor(min($0 * squeeze + extra, Double(30 + 4 * letter)))) }
        let high = Double(street - max(10, line * 2 + 8)), biggest = Double(things[0].bytes)
        var plots = [Plot](repeating: Plot(x: 0, width: 0, height: 0), count: count)
        var x = max(1, (width - widths.reduce(0, +)) / 2)
        for index in things.indices.sorted(by: { (random(things[$0].seed, 3), $0) < (random(things[$1].seed, 3), $1) }) {
            plots[index] = Plot(x: x, width: widths[index] - 1, height: max(5, whole(high * (Double(things[index].bytes) / biggest).squareRoot())))
            x += widths[index]
        }
        streets[node] = plots
        return plots
    }

    /// The buildings of a neighbourhood, `scale` times as large as in its own scene.
    private func drawBlock(_ x: Double, _ y: Double, _ scale: Double, _ node: Int, owner: Int?) {
        let ground = y + (Double(street) - middle.y) * scale, across = Double(width) * scale
        if scale < 1 {
            for column in span(x, across * 0.44, width) {
                tint(column, whole(ground), 0x8d95a6, 0.8, owner)
                if across > 20 { tint(column, whole(ground) + 1, 0x252a36, 0.8, owner) }
            }
        }
        let plots = plots(node)
        for (index, thing) in things(in: node).enumerated() {
            let plot = plots[index], left = whole(x + (Double(plot.x) - middle.x) * scale)
            let right = max(left + 1, whole(x + (Double(plot.x + plot.width) - middle.x) * scale)), up = max(1, whole(Double(plot.height) * scale))
            if thing.isFolder, let building = thing.node {
                drawHouse(left, right - left, whole(ground), up, seed: thing.seed, owner: owner ?? index, wall: wall(thing.seed), floors: floorShares(building))
            } else {
                drawHouse(left, right - left, whole(ground), up, seed: thing.seed, owner: owner ?? index, kind: Kind(thing.name))
            }
        }
    }

    func drawNeighbourhood(_ node: Int) {
        let ground = street, seed = seed(of: node), plots = plots(node), shell = shell
        drawDusk(ground: ground, seed: seed)
        var x = 3
        while x < width {
            if random(x, seed) < 0.5 { drawTree(x, ground, seed: seed) } else { drawLamp(x, ground) }
            x += 15 + floor(random(seed, x) * 9)
        }
        drawBlock(middle.x, middle.y, 1, node, owner: nil)
        for (index, thing) in things(in: node).enumerated() {
            let plot = plots[index], from = max(0, min(width, plot.x)), columns = from..<max(from, min(width, plot.x + plot.width))
            for column in columns { owners[ground * width + column] = Int16(index) }
            // The size stands above whatever is on the roof.
            var top = max(0, ground - plot.height)
            for row in max(0, top - 8)..<top {
                if columns.contains(where: { !backdrop[row * width + $0] && owners[row * width + $0] != index }) { top = row; break }
            }
            let center = Double(plot.x) + Double(plot.width) / 2
            tags.append(.init(thing: index, x: center, y: Double(ground + 2), width: Double(plot.width), isCentered: true, wraps: true, sizeY: Double(max(0, top - line))))
            if thing.isFolder {
                addDoor(
                    index, center, Double(ground) - Double(plot.height) / 2, Double(shell.x) + Double(shell.width) / 2, Double(shell.ground) - Double(shell.height) / 2,
                    Double(plot.width) / Double(shell.width), Double(plot.height) / Double(shell.height)
                )
            }
        }
        drawCar(floor(Double(width) * 0.2), ground, 0xb8483f)
        drawCar(floor(Double(width) * 0.63), ground, 0x4f79b0)
    }
}

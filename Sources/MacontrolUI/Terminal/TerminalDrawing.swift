import Foundation

/// Shapes in a grid of characters. A cell is two square pixels on top of each other: "▀" with two colours.
nonisolated extension TerminalCanvas {
    mutating func pixel(_ x: Int, _ halfRow: Int, _ color: UInt32) {
        guard halfRow >= 0, var cell = cell(x, halfRow / 2) else { return }
        if cell.character != "▀" { cell = Cell(character: "▀", foreground: cell.background, background: cell.background) }
        if halfRow % 2 == 0 { cell.foreground = color } else { cell.background = color }
        set(x, halfRow / 2, cell)
    }

    /// A picture that is as wide as `area` and has two pixels for each of its rows.
    mutating func draw(_ pixels: [UInt32], in area: TerminalArea) {
        guard pixels.count == area.width * area.height * 2 else { return }
        for y in 0..<area.height {
            for x in 0..<area.width {
                let top = pixels[y * 2 * area.width + x], bottom = pixels[(y * 2 + 1) * area.width + x]
                set(area.x + x, area.y + y, top == bottom ? Cell(background: top) : Cell(character: "▀", foreground: top, background: bottom))
            }
        }
    }

    /// A filled box with round corners, half a cell smaller than its area on every side.
    mutating func card(_ area: TerminalArea, _ color: UInt32) {
        guard area.width > 1, area.height > 0 else { return }
        let last = (x: area.right - 1, y: area.bottom - 1)
        guard area.height > 1 else {
            fill(TerminalArea(x: area.x + 1, y: area.y, width: area.width - 2, height: 1), color)
            edge(area.x, area.y, "▐", color)
            return edge(last.x, area.y, "▌", color)
        }
        fill(area.inset(1, 1), color)
        for x in area.x + 1..<max(last.x, area.x + 1) {
            edge(x, area.y, "▄", color)
            edge(x, last.y, "▀", color)
        }
        for y in area.y + 1..<max(last.y, area.y + 1) {
            edge(area.x, y, "▐", color)
            edge(last.x, y, "▌", color)
        }
        for (x, y, corner) in [(area.x, area.y, "▗"), (last.x, area.y, "▖"), (area.x, last.y, "▝"), (last.x, last.y, "▘")] as [(Int, Int, Character)] { edge(x, y, corner, color) }
    }

    /// Part of a cell in one colour over what is there.
    mutating func edge(_ x: Int, _ y: Int, _ character: Character, _ color: UInt32) {
        set(x, y, Cell(character: character, foreground: color, background: ground(x, y)))
    }

    /// Text in a small box. Returns the columns it took.
    @discardableResult
    mutating func pill(_ text: String, x: Int, y: Int, style: TerminalStyle = .plain, color: UInt32) -> Int {
        let width = Self.width(of: text)
        card(TerminalArea(x: x, y: y, width: width + 2, height: 1), color)
        put(text, x: x + 1, y: y, style: style)
        return width + 2
    }

    /// A bar that is exact to an eighth of a cell.
    mutating func bar(x: Int, y: Int, width: Int, share: Double, color: UInt32, track: UInt32) {
        guard width > 0 else { return }
        let eighths = Int((min(max(share, 0), 1) * Double(width * 8)).rounded())
        for column in 0..<width {
            let filled = min(max(eighths - column * 8, 0), 8)
            set(x + column, y, filled == 8 ? Cell(background: color) : Cell(character: Array(" ▏▎▍▌▋▊▉")[filled], foreground: color, background: track))
        }
    }

    /// A ring of shares, as large as `area` allows. Returns the line of its middle and the first one under it.
    @discardableResult
    mutating func donut(_ slices: [(bytes: UInt64, color: UInt32)], in area: TerminalArea, ground: UInt32, thickness: Double = 0.4) -> (middle: Int, end: Int) {
        let rows = min(area.height, area.width / 2 - 1), total = Double(max(slices.reduce(0) { $0 + $1.bytes }, 1))
        guard rows > 3 else { return (area.y, area.y) }
        var pieces: [TerminalRings.Piece] = [], angle = 0.0
        for slice in slices where slice.bytes > 0 {
            let end = angle + Double(slice.bytes) / total * 2 * .pi
            pieces.append(TerminalRings.Piece(start: angle, end: end, inner: Double(rows) * (1 - thickness), outer: Double(rows), color: slice.color))
            angle = end
        }
        var pixels = [UInt32](repeating: ground, count: area.width * rows * 2)
        TerminalRings(pieces).paint(on: &pixels, width: area.width, centerX: Double(area.width) / 2, centerY: Double(rows))
        draw(pixels, in: TerminalArea(x: area.x, y: area.y, width: area.width, height: rows))
        return (area.y + (rows - 1) / 2, area.y + rows)
    }

    // MARK: Large numbers

    private static let digits: [Character: [Int]] = [
        "0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [7, 1, 7, 4, 7], "3": [7, 1, 7, 1, 7], "4": [5, 5, 7, 1, 1], "5": [7, 4, 7, 1, 7], "6": [7, 4, 7, 5, 7],
        "7": [7, 1, 2, 2, 2], "8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 7],
    ]

    static func numberWidth(_ text: String) -> Int { max(0, text.reduce(0) { $0 + (digits[$1] == nil ? 2 : 4) } - 1) }

    /// A number five pixels high. Returns its width.
    @discardableResult
    mutating func number(_ text: String, x: Int, halfRow: Int, color: UInt32 = Orbit.text) -> Int {
        var column = x
        for character in text {
            if let rows = Self.digits[character] {
                for (row, bits) in rows.enumerated() { for bit in 0..<3 where bits & 4 >> bit != 0 { pixel(column + bit, halfRow + row, color) } }
                column += 4
            } else {
                pixel(column, halfRow + 4, color)
                if character == "," { pixel(column, halfRow + 5, color) }
                column += 2
            }
        }
        return column - x - 1
    }

    /// A size as a large number with its unit beside it: "90.7" and "GB". Two and a half rows high.
    mutating func size(_ text: String, _ note: String = "", x: Int, y: Int, width: Int) {
        let parts = text.split(whereSeparator: \.isWhitespace), number = String(parts.first ?? "")
        guard Self.numberWidth(number) + 4 <= width else {
            put(text + (note.isEmpty ? "" : " " + note), x: x, y: y, width: width, style: .bold)
            return
        }
        let across = self.number(number, x: x, halfRow: y * 2)
        put(parts.dropFirst().joined(separator: " ") + (note.isEmpty ? "" : " " + note), x: x + across + 1, y: y + 2, width: max(0, width - across - 1), style: .dim)
    }
}

/// Rings around a middle, for donuts and the sunburst: pieces of a circle with soft edges.
nonisolated struct TerminalRings: Sendable {
    /// Angles in radians, clockwise from the top. Radii in pixels.
    struct Piece: Sendable {
        var start, end, inner, outer: Double
        var color: UInt32
    }

    /// The pieces of each ring by angle, so a pixel finds its piece without asking all of them.
    private var rings: [(inner: Double, outer: Double, pieces: [Piece])] = []

    init(_ pieces: [Piece]) {
        for (_, ring) in Dictionary(grouping: pieces, by: \.inner) {
            rings.append((ring[0].inner, ring.map(\.outer).max() ?? 0, ring.sorted { $0.start < $1.start }))
        }
    }

    private func piece(_ distance: Double, _ angle: Double) -> Piece? {
        for ring in rings where distance >= ring.inner && distance < ring.outer {
            var low = 0, high = ring.pieces.count
            while low < high {
                let middle = (low + high) / 2
                if ring.pieces[middle].start <= angle { low = middle + 1 } else { high = middle }
            }
            if low > 0, angle < ring.pieces[low - 1].end { return ring.pieces[low - 1] }
        }
        return nil
    }

    /// Paints the rings over a picture that is `width` pixels wide.
    func paint(on pixels: inout [UInt32], width: Int, centerX: Double, centerY: Double, opacity: Double = 1) {
        let reach = (rings.map(\.outer).max() ?? 0) + 1, height = pixels.count / max(width, 1)
        for y in max(0, Int(centerY - reach))..<max(0, min(height, Int(centerY + reach) + 1)) {
            for x in max(0, Int(centerX - reach))..<max(0, min(width, Int(centerX + reach) + 1)) {
                let ground = pixels[y * width + x]
                var red = 0, green = 0, blue = 0, hits = 0
                // Nine points in every pixel.
                for sample in 0..<9 {
                    let across = Double(x) + (Double(sample % 3) + 0.5) / 3 - centerX, down = Double(y) + (Double(sample / 3) + 0.5) / 3 - centerY
                    let distance = hypot(across, down), turn = atan2(across, -down), angle = turn < 0 ? turn + 2 * .pi : turn
                    var color = ground
                    if let piece = piece(distance, angle), distance < piece.outer - 0.45 {
                        // A hairline between neighbours, as wide at every radius.
                        let gap = 0.32 / max(distance, 0.1)
                        if piece.end - piece.start > 6.28 || angle - piece.start > gap && piece.end - angle > gap { (color, hits) = (piece.color, hits + 1) }
                    }
                    red += Int(color >> 16 & 255)
                    green += Int(color >> 8 & 255)
                    blue += Int(color & 255)
                }
                guard hits > 0 else { continue }
                let color = UInt32((red + 4) / 9) << 16 | UInt32((green + 4) / 9) << 8 | UInt32((blue + 4) / 9)
                pixels[y * width + x] = opacity < 1 ? Pixel.mix(ground, color, opacity) : color
            }
        }
    }
}

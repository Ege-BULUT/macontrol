import AgentKit
import Foundation

/// The terminal UI's colours, as 0xRRGGBB. It brings its own background, so it looks the same in every theme.
nonisolated enum Orbit {
    static let background: UInt32 = 0x141518, side: UInt32 = 0x1c1e23, card: UInt32 = 0x202329, panel: UInt32 = 0x262a31, row: UInt32 = 0x2c3038
    static let line: UInt32 = 0x3b404a, raised: UInt32 = 0x434955
    static let text: UInt32 = 0xf0f2f5, dim: UInt32 = 0x9aa1ad, accent: UInt32 = 0x3b9bff, bright: UInt32 = 0x6ab4ff
    /// Text on the accent colour.
    static let ink: UInt32 = 0x06111f
    static let safe: UInt32 = 0x58d68d, caution: UInt32 = 0xffb454, danger: UInt32 = 0xff5c6c

    /// The colour of the `slot`-th thing on a map, as in the window.
    static func branch(_ slot: Int?, depth: Int = 0) -> UInt32 {
        let color = MapPalette.rgb(branch: slot, depth: depth, dark: true)
        return UInt32(color.red) << 16 | UInt32(color.green) << 8 | UInt32(color.blue)
    }

    /// Text that can be read on a colour.
    static func text(on color: UInt32) -> UInt32 {
        func linear(_ shift: UInt32) -> Double { pow(Double(color >> shift & 255) / 255, 2.2) }
        return 0.2126 * linear(16) + 0.7152 * linear(8) + 0.0722 * linear(0) > 0.2 ? ink : text
    }

    /// The code for a colour in a terminal with 16 million colours, or the nearest of the 240 fixed ones.
    static func code(_ color: UInt32, isBackground: Bool, trueColor: Bool) -> String {
        let red = Int(color >> 16 & 255), green = Int(color >> 8 & 255), blue = Int(color & 255), kind = isBackground ? 48 : 38
        if trueColor { return "\(kind);2;\(red);\(green);\(blue)" }
        func level(_ value: Int) -> Int { value < 48 ? 0 : value < 115 ? 1 : (value - 35) / 40 }
        func distance(_ r: Int, _ g: Int, _ b: Int) -> Int { (r - red) * (r - red) + (g - green) * (g - green) + (b - blue) * (b - blue) }
        let (r, g, b) = (level(red), level(green), level(blue)), steps = [0, 95, 135, 175, 215, 255]
        let gray = min(max(((red + green + blue) / 3 - 3) / 10, 0), 23), shade = 8 + gray * 10
        let isGray = distance(shade, shade, shade) < distance(steps[r], steps[g], steps[b])
        return "\(kind);5;\(isGray ? 232 + gray : 16 + 36 * r + 6 * g + b)"
    }
}

nonisolated struct TerminalStyle: Hashable, Sendable {
    var foreground = Orbit.text
    /// Nil keeps what is behind the text.
    var background: UInt32?
    var isBold = false

    static let plain = TerminalStyle()
    static let bold = TerminalStyle(isBold: true)
    static let dim = TerminalStyle(foreground: Orbit.dim)
    static let caution = TerminalStyle(foreground: Orbit.caution)
}

/// A place on the screen, in characters.
nonisolated struct TerminalArea: Hashable, Sendable {
    var x: Int, y: Int, width: Int, height: Int
    var right: Int { x + width }
    var bottom: Int { y + height }

    func contains(_ column: Int, _ row: Int) -> Bool { column >= x && column < right && row >= y && row < bottom }
    func inset(_ columns: Int, _ rows: Int) -> TerminalArea {
        TerminalArea(x: x + columns, y: y + rows, width: max(0, width - 2 * columns), height: max(0, height - 2 * rows))
    }

    /// Takes lines off the top.
    mutating func cut(_ lines: Int) -> TerminalArea {
        let top = TerminalArea(x: x, y: y, width: width, height: max(0, min(lines, height)))
        y += top.height
        height -= top.height
        return top
    }

    /// Takes lines off the bottom.
    mutating func cutBottom(_ lines: Int) -> TerminalArea {
        height = max(0, height - lines)
        return TerminalArea(x: x, y: y + height, width: width, height: lines)
    }
}

/// A grid of characters, drawn by the screens and sent to the terminal as the cells that changed. Nothing here talks to
/// a terminal, so tests read what a screen would show.
nonisolated struct TerminalCanvas: Sendable, Equatable {
    struct Cell: Hashable, Sendable {
        /// Nil behind the right half of a wide character.
        var character: Character? = " "
        var foreground = Orbit.text
        var background = Orbit.background
        var isBold = false
    }

    let columns: Int
    let rows: Int
    private(set) var cells: [Cell]

    init(columns: Int, rows: Int) {
        self.columns = max(columns, 1)
        self.rows = max(rows, 1)
        cells = Array(repeating: Cell(), count: self.columns * self.rows)
    }

    func cell(_ x: Int, _ y: Int) -> Cell? { x >= 0 && y >= 0 && x < columns && y < rows ? cells[y * columns + x] : nil }

    mutating func set(_ x: Int, _ y: Int, _ cell: Cell) {
        if x >= 0, y >= 0, x < columns, y < rows { cells[y * columns + x] = cell }
    }

    /// The colour behind text at a place; between the two halves of a picture's cell.
    func ground(_ x: Int, _ y: Int) -> UInt32 {
        guard let cell = cell(x, y) else { return Orbit.background }
        return cell.character == "▀" ? Pixel.mix(cell.foreground, cell.background, 0.5) : cell.background
    }

    /// Writes one line and returns the columns it took. Longer text ends in "…", or keeps both its ends for paths.
    @discardableResult
    mutating func put(_ text: String, x: Int, y: Int, width: Int? = nil, style: TerminalStyle = .plain, middle: Bool = false) -> Int {
        let room = min(width ?? .max, columns - x)
        guard room > 0, (0..<rows).contains(y), x >= 0 else { return 0 }
        var column = x
        for character in Self.fit(text.printable, to: room, middle: middle) {
            let size = Self.width(of: character)
            guard size > 0, column + size <= columns else { continue }
            for (index, part) in [character, nil].prefix(size).enumerated() {
                set(column + index, y, Cell(character: part, foreground: style.foreground, background: style.background ?? ground(column + index, y), isBold: style.isBold))
            }
            column += size
        }
        return column - x
    }

    /// Writes text that ends before column `x`.
    mutating func put(_ text: String, endingAt x: Int, y: Int, style: TerminalStyle = .plain) {
        put(text, x: max(0, x - Self.width(of: text)), y: y, style: style)
    }

    mutating func put(_ text: String, centeredIn area: TerminalArea, y: Int, style: TerminalStyle = .plain) {
        let text = Self.fit(text, to: area.width)
        put(text, x: area.x + (area.width - Self.width(of: text)) / 2, y: y, style: style)
    }

    mutating func fill(_ area: TerminalArea, _ color: UInt32) {
        for y in max(area.y, 0)..<max(min(area.bottom, rows), max(area.y, 0)) {
            for x in max(area.x, 0)..<max(min(area.right, columns), max(area.x, 0)) { cells[y * columns + x] = Cell(background: color) }
        }
    }

    /// Everything drawn so far steps back.
    mutating func shade(_ share: Double) {
        for index in cells.indices {
            cells[index].foreground = Pixel.mix(cells[index].foreground, 0x08090b, share)
            cells[index].background = Pixel.mix(cells[index].background, 0x08090b, share)
        }
    }

    /// What one row says, for tests and for finding text.
    func text(row: Int) -> String { String(cells[row * columns..<(row + 1) * columns].compactMap(\.character)) }
    var text: String { (0..<rows).map(text(row:)).joined(separator: "\n") }

    /// Terminal codes that turn `old` into this canvas: only the cells that differ, so an idle screen sends nothing.
    func changes(from old: TerminalCanvas?, trueColor: Bool) -> String {
        let old = old?.columns == columns && old?.rows == rows ? old : nil
        var output = old == nil ? "\u{1B}[0m\u{1B}[2J" : ""
        var pen: Cell?, cursor = -1
        for index in cells.indices {
            let cell = cells[index]
            guard let character = cell.character, old?.cells[index] != cell else { continue }
            if cursor != index { output += "\u{1B}[\(index / columns + 1);\(index % columns + 1)H" }
            if pen?.isBold != cell.isBold { output += cell.isBold ? "\u{1B}[1m" : "\u{1B}[22m" }
            if pen?.foreground != cell.foreground { output += "\u{1B}[" + Orbit.code(cell.foreground, isBackground: false, trueColor: trueColor) + "m" }
            if pen?.background != cell.background { output += "\u{1B}[" + Orbit.code(cell.background, isBackground: true, trueColor: trueColor) + "m" }
            output.append(character)
            pen = cell
            cursor = index + Self.width(of: character)
            // The cursor does not go to the next line by itself.
            if cursor % columns == 0 { cursor = -1 }
        }
        return output.isEmpty ? "" : output + "\u{1B}[0m"
    }

    // MARK: Measuring text

    // ponytail: the common wide ranges, not the whole Unicode table. A rarer wide character shifts the rest of its own
    // row by one column.
    static func width(of character: Character) -> Int {
        guard let first = character.unicodeScalars.first else { return 0 }
        if first.value < 0x300 { return first.properties.generalCategory == .control ? 0 : 1 }
        if first.properties.generalCategory == .nonspacingMark { return 0 }
        if first.properties.isEmojiPresentation || character.unicodeScalars.contains(where: { $0.value == 0xFE0F }) { return 2 }
        switch first.value {
        case 0x1100...0x115F, 0x2E80...0x303E, 0x3041...0xA4CF, 0xAC00...0xD7A3, 0xF900...0xFAFF, 0xFE30...0xFE6F, 0xFF00...0xFF60, 0xFFE0...0xFFE6,
             0x20000...0x3FFFD: return 2
        default: return 1
        }
    }

    static func width(of text: String) -> Int { text.reduce(0) { $0 + width(of: $1) } }

    static func fit(_ text: String, to room: Int, middle: Bool = false) -> String {
        guard width(of: text) > room else { return text }
        guard room > 1 else { return room == 1 ? "…" : "" }
        func prefix(_ characters: some Sequence<Character>, _ room: Int) -> [Character] {
            var used = 0
            return Array(characters.prefix { used += width(of: $0); return used <= room })
        }
        guard middle else { return String(prefix(text, room - 1)) + "…" }
        let tail = prefix(text.reversed(), (room - 1) / 2)
        return String(prefix(text, room - 1 - (room - 1) / 2)) + "…" + String(tail.reversed())
    }

    /// Lines of at most `room` columns, broken at spaces where there are any.
    static func wrap(_ text: String, to room: Int) -> [String] {
        guard room > 0 else { return [] }
        var lines: [String] = []
        for paragraph in text.split(separator: "\n", omittingEmptySubsequences: false) {
            var line = ""
            for word in paragraph.split(separator: " ") {
                var word = String(word).printable
                if !line.isEmpty, width(of: line) + 1 + width(of: word) <= room { line += " " + word; continue }
                if !line.isEmpty { lines.append(line) }
                while width(of: word) > room {
                    var used = 0
                    let head = word.prefix { used += width(of: $0); return used <= room }
                    // A wide character in a one-column room: give up on it instead of looping.
                    guard !head.isEmpty else { word = ""; break }
                    lines.append(String(head))
                    word.removeFirst(head.count)
                }
                line = word
            }
            lines.append(line)
        }
        return lines
    }
}

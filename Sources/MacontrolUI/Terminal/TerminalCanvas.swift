import AgentKit
import CoreGraphics
import Foundation

/// A colour in the terminal: its own foreground, one of its theme's colours, or an exact one.
nonisolated enum TerminalColor: Hashable, Sendable {
    case standard
    /// 0-15, from the user's theme, so status text stays readable on their background.
    case theme(Int)
    case rgb(UInt8, UInt8, UInt8)

    static let accent = TerminalColor.rgb(0, 99, 215)
    static let white = TerminalColor.rgb(255, 255, 255)
    static let caution = TerminalColor.theme(3)
    static let success = TerminalColor.theme(2)
    static let danger = TerminalColor.theme(1)

    init(_ color: MapPalette.RGB) { self = .rgb(UInt8(color.red), UInt8(color.green), UInt8(color.blue)) }
    private init(_ red: UInt8, _ green: UInt8, _ blue: UInt8) { self = .rgb(red, green, blue) }

    func code(background: Bool, trueColor: Bool) -> String {
        switch self {
        case .standard: return background ? "49" : "39"
        case .theme(let index): return index < 8 ? "\((background ? 40 : 30) + index)" : "\((background ? 100 : 90) + index - 8)"
        case .rgb(let red, let green, let blue):
            if trueColor { return "\(background ? 48 : 38);2;\(red);\(green);\(blue)" }
            // The 6x6x6 cube every terminal with 256 colours has.
            func level(_ value: UInt8) -> Int { value < 48 ? 0 : value < 115 ? 1 : (Int(value) - 35) / 40 }
            return "\(background ? 48 : 38);5;\(16 + 36 * level(red) + 6 * level(green) + level(blue))"
        }
    }
}

nonisolated struct TerminalStyle: Hashable, Sendable {
    var foreground = TerminalColor.standard
    var background = TerminalColor.standard
    var isBold = false
    var isDim = false

    static let plain = TerminalStyle()
    static let bold = TerminalStyle(isBold: true)
    static let dim = TerminalStyle(isDim: true)
    static let selected = TerminalStyle(foreground: .white, background: .accent)
    static let caution = TerminalStyle(foreground: .caution)
}

/// A grid of characters, drawn by the screens and sent to the terminal as the rows that changed. Nothing here talks to
/// a terminal, so tests read what a screen would show.
nonisolated struct TerminalCanvas: Sendable, Equatable {
    struct Cell: Hashable, Sendable {
        /// Nil behind the right half of a wide character.
        var character: Character? = " "
        var style = TerminalStyle.plain
    }

    let columns: Int
    let rows: Int
    private(set) var cells: [Cell]

    init(columns: Int, rows: Int) {
        self.columns = max(columns, 1)
        self.rows = max(rows, 1)
        cells = Array(repeating: Cell(), count: self.columns * self.rows)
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
            cells[y * columns + column] = Cell(character: character, style: style)
            if size == 2 { cells[y * columns + column + 1] = Cell(character: nil, style: style) }
            column += size
        }
        return column - x
    }

    /// Writes text that ends at column `x`.
    mutating func put(_ text: String, endingAt x: Int, y: Int, style: TerminalStyle = .plain) {
        put(text, x: max(0, x - Self.width(of: text)), y: y, style: style)
    }

    mutating func fill(x: Int, y: Int, width: Int, height: Int = 1, _ character: Character = " ", style: TerminalStyle = .plain) {
        for row in max(y, 0)..<max(min(y + height, rows), max(y, 0)) {
            for column in max(x, 0)..<max(min(x + width, columns), max(x, 0)) { cells[row * columns + column] = Cell(character: character, style: style) }
        }
    }

    /// What one row says, for tests and for finding text.
    func text(row: Int) -> String { String(cells[row * columns..<(row + 1) * columns].compactMap(\.character)) }
    var text: String { (0..<rows).map(text(row:)).joined(separator: "\n") }

    func style(x: Int, y: Int) -> TerminalStyle { cells[y * columns + x].style }

    /// Terminal codes that turn `old` into this canvas.
    func changes(from old: TerminalCanvas?, trueColor: Bool) -> String {
        let isSameSize = old?.columns == columns && old?.rows == rows
        var output = isSameSize ? "" : "\u{1B}[0m\u{1B}[2J"
        for row in 0..<rows {
            let line = cells[row * columns..<(row + 1) * columns]
            if isSameSize, let old, old.cells[row * columns..<(row + 1) * columns] == line { continue }
            output += "\u{1B}[\(row + 1);1H"
            var style: TerminalStyle?
            for cell in line {
                guard let character = cell.character else { continue }
                if cell.style != style {
                    style = cell.style
                    output += "\u{1B}[0" + (cell.style.isBold ? ";1" : "") + (cell.style.isDim ? ";2" : "")
                        + ";" + cell.style.foreground.code(background: false, trueColor: trueColor)
                        + ";" + cell.style.background.code(background: true, trueColor: trueColor) + "m"
                }
                output.append(character)
            }
            output += "\u{1B}[0m"
        }
        return output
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

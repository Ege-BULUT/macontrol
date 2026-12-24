import Foundation

nonisolated enum TerminalKey: Hashable, Sendable {
    case character(Character)
    case up, down, left, right, pageUp, pageDown, home, end
    case enter, escape, backspace, tab, backTab
    /// ⌃ and a letter.
    case control(Character)
}

/// Turns what the terminal sends into keys. Pasted text is dropped: a clipboard must not be able to press "y".
nonisolated struct TerminalKeyReader: Sendable {
    private var isPasting = false

    mutating func keys(from bytes: [UInt8]) -> [TerminalKey] {
        var keys: [TerminalKey] = []
        var rest = bytes[...]
        while let byte = rest.popFirst() {
            if byte == 0x1B, let next = rest.first, next == UInt8(ascii: "[") || next == UInt8(ascii: "O") {
                rest.removeFirst()
                var sequence = ""
                while let part = rest.popFirst() {
                    sequence.unicodeScalars.append(Unicode.Scalar(part))
                    if (0x40...0x7E).contains(part) { break }
                }
                if sequence == "200~" { isPasting = true } else if sequence == "201~" { isPasting = false } else if !isPasting, let key = Self.sequences[sequence] { keys.append(key) }
                continue
            }
            if isPasting { continue }
            switch byte {
            case 0x1B: keys.append(.escape)
            case 0x0D, 0x0A: keys.append(.enter)
            case 0x7F, 0x08: keys.append(.backspace)
            case 0x09: keys.append(.tab)
            case 0x01...0x1A: keys.append(.control(Character(Unicode.Scalar(byte + 0x60))))
            case 0x20..<0x80: keys.append(.character(Character(Unicode.Scalar(byte))))
            default:
                // The rest of one UTF-8 character.
                var character = [byte]
                while let next = rest.first, next & 0xC0 == 0x80 { character.append(next); rest.removeFirst() }
                if let text = String(bytes: character, encoding: .utf8), let first = text.first { keys.append(.character(first)) }
            }
        }
        return keys
    }

    private static let sequences: [String: TerminalKey] = [
        "A": .up, "B": .down, "C": .right, "D": .left, "H": .home, "F": .end, "1~": .home, "4~": .end, "5~": .pageUp, "6~": .pageDown, "Z": .backTab,
    ]
}

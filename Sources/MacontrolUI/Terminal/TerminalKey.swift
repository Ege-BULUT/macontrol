import Foundation

nonisolated enum TerminalKey: Hashable, Sendable {
    case character(Character)
    case up, down, left, right, pageUp, pageDown, home, end
    case enter, escape, backspace, tab, backTab
    /// ⌃ and a letter.
    case control(Character)
    case mouse(TerminalMouse)
    /// Text for a field that is being typed in. Nowhere else does it do anything: a clipboard must not be able to press "y".
    case paste(String)
}

/// What the pointer did, and the cell it is over.
nonisolated struct TerminalMouse: Hashable, Sendable {
    enum Action: Hashable, Sendable { case move, click, secondClick, wheelUp, wheelDown }
    var action: Action
    var x: Int
    var y: Int
}

/// Turns what the terminal sends into keys.
nonisolated struct TerminalKeyReader: Sendable {
    private var isPasting = false
    private var pasted: [UInt8] = []
    /// The start of a sequence whose rest has not arrived. Read as keys, "ESC[<0;10;5" and "m" would press m.
    private var rest: [UInt8] = []

    /// Escape is also how every sequence starts, so it is known only when nothing follows it.
    var isWaiting: Bool { !rest.isEmpty }

    /// Nothing followed.
    mutating func flush() -> [TerminalKey] {
        defer { rest = [] }
        return rest == [0x1B] && !isPasting ? [.escape] : []
    }

    mutating func keys(from bytes: [UInt8]) -> [TerminalKey] {
        var keys: [TerminalKey] = []
        var bytes = (rest + bytes)[...]
        rest = []
        while let byte = bytes.first {
            if byte == 0x1B, bytes.count == 1 { rest = [byte]; break }
            if byte == 0x1B, let next = bytes.dropFirst().first, next == UInt8(ascii: "[") || next == UInt8(ascii: "O") {
                guard let end = bytes.dropFirst(2).firstIndex(where: { (0x40...0x7E).contains($0) }) else {
                    // Nothing a terminal sends is this long.
                    if bytes.count < 64 { rest = Array(bytes) }
                    break
                }
                let sequence = String(decoding: bytes[bytes.index(bytes.startIndex, offsetBy: 2)...end], as: UTF8.self)
                bytes = bytes[(end + 1)...]
                if sequence == "200~" { (isPasting, pasted) = (true, []) } else if sequence == "201~" {
                    if isPasting { keys.append(.paste(String(decoding: pasted, as: UTF8.self))) }
                    isPasting = false
                } else if !isPasting, let key = Self.sequences[sequence] ?? Self.mouse(sequence) { keys.append(key) }
                continue
            }
            bytes.removeFirst()
            if isPasting {
                // No path and no name is longer, and a control character is no part of one.
                if byte >= 0x20, byte != 0x7F, pasted.count < 4096 { pasted.append(byte) }
                continue
            }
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
                while let next = bytes.first, next & 0xC0 == 0x80 { character.append(next); bytes.removeFirst() }
                if let text = String(bytes: character, encoding: .utf8), let first = text.first { keys.append(.character(first)) }
            }
        }
        return keys
    }

    /// "<button;column;row", then M for down or m for up.
    private static func mouse(_ sequence: String) -> TerminalKey? {
        guard sequence.first == "<", let last = sequence.last, last == "M" || last == "m" else { return nil }
        let parts = sequence.dropFirst().dropLast().split(separator: ";").compactMap { Int($0) }
        guard parts.count == 3, parts[1] > 0, parts[2] > 0 else { return nil }
        let button = parts[0]
        let action: TerminalMouse.Action = switch (button & 64 != 0, button & 32 != 0, button & 3, last) {
        case (true, _, 0, _): .wheelUp
        case (true, _, 1, _): .wheelDown
        case (false, false, 0, "M"): .click
        case (false, false, 2, "M"): .secondClick
        default: .move
        }
        return .mouse(TerminalMouse(action: action, x: parts[1] - 1, y: parts[2] - 1))
    }

    private static let sequences: [String: TerminalKey] = [
        "A": .up, "B": .down, "C": .right, "D": .left, "H": .home, "F": .end, "1~": .home, "4~": .end, "5~": .pageUp, "6~": .pageDown, "Z": .backTab,
    ]
}

import CoreGraphics
import Foundation
import MacontrolCore

/// Names and sizes on a picture, in the units of whoever draws them: points in a window, characters in a terminal.
nonisolated struct CosmosLabel: Sendable {
    struct Row: Sendable {
        let text: String
        /// The name; sizes are quieter.
        let isName: Bool
        var frame: CGRect
    }

    /// How large text is in the units of the view.
    struct Metrics {
        /// An average letter.
        let letter: Double
        let line: Double
        let width: (_ text: String, _ isName: Bool) -> Double
        let fit: (_ text: String, _ isName: Bool, _ width: Double) -> String
    }

    /// Index in the picture's things.
    let thing: Int
    var rows: [Row]
    var frame: CGRect
    var isChosen = false
    /// Under the pointer or chosen: the whole name on one plate, with a button for the Discard Pile.
    var isLarge = false
    /// How dark the plate behind it is.
    var plate = 0.55
    var button: CGRect?
    /// A line from here to the name, at the height of its first row.
    var tick: Double?

    /// The chosen thing's label comes first, then the one under the pointer, then by size. A label without room waits
    /// until the pointer asks for it. `scale` is the size of a pixel in view units.
    static func place(on picture: CosmosPicture, in size: CGSize, chosen: Int?, hovered: Int?, metrics: Metrics) -> [CosmosLabel] {
        let scaleX = size.width / Double(picture.width), scaleY = size.height / Double(picture.height), letter = metrics.letter, line = metrics.line
        func rank(_ tag: CosmosPicture.Tag) -> Int { tag.thing == hovered ? 0 : tag.thing == chosen ? 1 : tag.thing + 2 }
        var labels: [CosmosLabel] = [], extra: [CosmosLabel] = []

        for tag in picture.tags.sorted(by: { rank($0) < rank($1) }) {
            let thing = picture.things[tag.thing], isLarge = rank(tag) < 2, bytes = thing.bytes.formattedBytes
            let room = tag.width * scaleX, height = tag.height.map { $0 * scaleY }
            if tag.isOnThing, !isLarge, room < 4 * letter || (height ?? .infinity) < line { continue }
            let hasButton = isLarge && thing.node != nil, button = 3 * letter
            // A name may be wider than its thing, up to a point.
            let least = tag.isOnThing || tag.wraps ? 0 : min(metrics.width(thing.name, true), 16 * letter)
            let limit = isLarge ? 30 * letter : tag.wraps ? max(room, 3 * letter) : min(max(max(room, least), 3 * letter), tag.isOnThing ? .infinity : 22 * letter)

            var texts: [(text: String, isName: Bool)] = []
            if tag.isOneLine {
                let size = "  " + bytes
                texts = [(metrics.fit(thing.name, true, max(4 * letter, room - metrics.width(size, true))) + size, true)]
            } else if tag.wraps, !isLarge {
                texts = fold(thing.name, limit, metrics).prefix(3).map { (metrics.fit($0, true, limit), true) }
            } else {
                texts = [(metrics.fit(thing.name, true, limit), true)]
                if isLarge || !tag.isOnThing || (height ?? .infinity) >= 2 * line { texts.append((bytes, false)) }
            }
            let widths = texts.map { metrics.width($0.text, $0.isName) }
            let across = max(widths.max() ?? 0, hasButton && texts.count > 1 ? (widths.last ?? 0) + letter + button : 0)
            var x = tag.x * scaleX - (tag.isCentered ? across / 2 : 0)
            x = min(max(x, letter), max(letter, size.width - across - letter))
            var y = min(max(tag.y * scaleY, 0), max(0, size.height - Double(texts.count) * line))
            // Whole characters in a terminal.
            if line == 1 { (x, y) = (x.rounded(.down), y.rounded(.down)) }
            var frame = CGRect(x: x, y: y, width: across, height: Double(texts.count) * line)
            func isFree(_ frame: CGRect) -> Bool { !labels.contains { $0.frame.insetBy(dx: -letter, dy: 0).intersects(frame.insetBy(dx: -letter * 0.99, dy: line * 0.01)) } }
            if !isFree(frame) {
                guard isLarge else { continue }
                let step = [1.0, -1, 2, -2, 3, -3, 4, -4].first { step in
                    let moved = frame.offsetBy(dx: 0, dy: step * line)
                    return moved.minY >= 0 && moved.maxY <= size.height && isFree(moved)
                }
                frame = frame.offsetBy(dx: 0, dy: (step ?? 0) * line)
            }

            var label = CosmosLabel(thing: tag.thing, rows: [], frame: frame, isChosen: tag.thing == chosen, isLarge: isLarge, plate: isLarge ? 0.86 : tag.hasPlate ? 0.7 : 0.55)
            for (index, (text, isName)) in texts.enumerated() {
                let indent = tag.isCentered && !(isLarge && !isName) ? (across - widths[index]) / 2 : 0
                label.rows.append(Row(text: text, isName: isName, frame: CGRect(
                    x: frame.minX + (line == 1 ? indent.rounded(.down) : indent), y: frame.minY + Double(index) * line, width: widths[index], height: line
                )))
            }
            if hasButton, texts.count > 1 { label.button = CGRect(x: frame.maxX - button, y: frame.maxY - line, width: button, height: line) }
            label.tick = tag.tick.map { $0 * scaleX }
            labels.append(label)

            if let top = tag.sizeY, !isLarge {
                let width = metrics.width(bytes, false), left = min(max(tag.x * scaleX - width / 2, 0), size.width - width)
                let place = CGRect(x: line == 1 ? left.rounded(.down) : left, y: line == 1 ? (top * scaleY).rounded(.down) : top * scaleY, width: width, height: line)
                extra.append(CosmosLabel(thing: tag.thing, rows: [Row(text: bytes, isName: false, frame: place)], frame: place, plate: 0.4))
            }
        }
        return labels + extra
    }

    private static func fold(_ name: String, _ width: Double, _ metrics: Metrics) -> [String] {
        var lines: [String] = [], line = ""
        for word in CosmosPainter.words(of: name, keepingSpaces: true) {
            if !line.isEmpty, metrics.width((line + word).trimmingCharacters(in: .whitespaces), true) > width {
                lines.append(line.trimmingCharacters(in: .whitespaces))
                line = word
            } else {
                line += word
            }
        }
        return lines + [line.trimmingCharacters(in: .whitespaces)]
    }
}

/// Marks on a picture: what the pointer is on, what is chosen, what is in the Discard Pile, and where an agent points.
nonisolated struct CosmosMarks: Equatable, Sendable {
    var hovered: Int?
    var chosen: Int?
    var staged: Set<Int> = []
    var spotlight: Int?

    var isEmpty: Bool { hovered == nil && chosen == nil && staged.isEmpty && spotlight == nil }

    /// A colour over each pixel, as 0xAARRGGBB.
    func overlay(on picture: CosmosPicture) -> [UInt32] {
        func paint(_ color: UInt32, _ share: Double) -> UInt32 { UInt32(share * 255) << 24 | color }
        let width = picture.width, height = picture.height
        var pixels = [UInt32](repeating: 0, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                let index = y * width + x, owner = Int(picture.owners[index]), isBackdrop = picture.backdrop[index]
                if let spotlight, owner != spotlight || isBackdrop { pixels[index] = paint(0x05070d, 0.6) }
                guard owner >= 0 else { continue }
                if staged.contains(owner), !isBackdrop {
                    pixels[index] = (x + y) % 4 < 2 ? paint(0xff4d4d, 0.62) : paint(0x160506, 0.45)
                } else if owner == hovered, !isBackdrop {
                    pixels[index] = paint(0xffffff, 0.13)
                }
                if owner == chosen, picture.hasOutlines, picture.isEdge(x: x, y: y) { pixels[index] = paint(0xffffff, 0.8) }
            }
        }
        // Without an outline of its own, a thing gets marks at the corners of the box around it.
        if let chosen, !picture.hasOutlines, let box = picture.bounds(of: chosen) {
            func mark(_ x: Int, _ y: Int) { if x >= 0, y >= 0, x < width, y < height { pixels[y * width + x] = paint(0xffffff, 0.85) } }
            let length = max(2, Int(Double(min(box.x.count, box.y.count)) * 0.16))
            for step in 0...length {
                for (x, right) in [(box.x.lowerBound - 1, 1), (box.x.upperBound + 1, -1)] {
                    for (y, down) in [(box.y.lowerBound - 1, 1), (box.y.upperBound + 1, -1)] {
                        mark(x + right * step, y)
                        mark(x, y + down * step)
                    }
                }
            }
        }
        return pixels
    }
}

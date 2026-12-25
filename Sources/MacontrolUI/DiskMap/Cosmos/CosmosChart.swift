import AppKit
import MacontrolCore
import SwiftUI

/// Pixels as an image, with hard edges at any size.
struct CosmosImage: View {
    let pixels: [UInt32]
    let width: Int
    let height: Int
    /// The pixels have their own opacity (0xAARRGGBB).
    var isOverlay = false

    var body: some View {
        if let image = Self.image(pixels, width: width, height: height, isOverlay: isOverlay) {
            Image(decorative: image, scale: 1).resizable().interpolation(.none)
        }
    }

    static func image(_ pixels: [UInt32], width: Int, height: Int, isOverlay: Bool) -> CGImage? {
        guard pixels.count == width * height, let provider = CGDataProvider(data: pixels.withUnsafeBytes { Data($0) } as CFData) else { return nil }
        let alpha: CGImageAlphaInfo = isOverlay ? .first : .noneSkipFirst
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: alpha.rawValue | CGBitmapInfo.byteOrder32Little.rawValue), provider: provider, decode: nil,
            shouldInterpolate: false, intent: .defaultIntent
        )
    }
}

extension View {
    /// The edge of a Cosmos picture, still or moving.
    func cosmosFrame() -> some View { clipShape(.rect(cornerRadius: 10)) }
}

/// A folder as a place. A click goes into a folder and picks a file; the label under the pointer has a button for the
/// Discard Pile.
struct CosmosChart: View {
    @Bindable var model: DiskMapModel
    let tree: ScanTree
    let layout: MapLayout
    @State private var hover: MapHover?

    var body: some View {
        if let picture = layout.picture {
            GeometryReader { proxy in chart(picture, size: proxy.size) }
                .cosmosFrame()
        }
    }

    private func chart(_ picture: CosmosPicture, size: CGSize) -> some View {
        let geometry = MapGeometry(layout: layout, size: size), hovered = hover?.element(in: layout)
        let labels = labels(picture, size: size, hovered: hovered), marks = marks(hovered: hovered)
        return ZStack {
            CosmosImage(pixels: picture.colors, width: picture.width, height: picture.height)
            if let fall = model.fall {
                // While the sheet is open the picture stands still.
                TimelineView(.animation(minimumInterval: picture.colors.count > 400_000 ? 1.0 / 30 : 1.0 / 60, paused: fall.isHeld)) { timeline in
                    CosmosImage(pixels: fall.frame(at: timeline.date.timeIntervalSinceReferenceDate) ?? picture.colors, width: picture.width, height: picture.height)
                }
            } else {
                if !marks.isEmpty { CosmosImage(pixels: marks.overlay(on: picture), width: picture.width, height: picture.height, isOverlay: true) }
                CosmosLabelLayer(labels: labels, picture: picture, staged: marks.staged)
            }
            if picture.things.isEmpty { Text("Empty folder").font(.callout).foregroundStyle(.white) }
        }
        .contentShape(.rect)
        .onContinuousHover { phase in
            switch phase {
            case .active(let location):
                // On a label, the thing it names.
                let thing = labels.first { $0.frame.contains(location) }?.thing ?? layout.element(at: geometry.toLayout(location))
                hover = thing.map { MapHover(key: layout.key, index: $0) }
            case .ended:
                hover = nil
            }
        }
        .gesture(SpatialTapGesture().onEnded { value in click(value.location, labels, geometry) })
        .contextMenu {
            // What is under the pointer is the old picture until the act is over.
            if model.fall == nil, let hovered, let node = layout.elements[hovered].node { DiskMapItemMenu(model: model, node: node) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(tree.name(of: layout.key.focus)) as a \(picture.scale.title.lowercased())")
        .accessibilityChildren {
            ForEach(layout.elements.indices, id: \.self) { index in
                let element = layout.elements[index]
                Rectangle()
                    .accessibilityLabel("\(picture.things[index].name), \(element.bytes.formattedBytes)")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { model.open(element.item) }
                    .accessibilityAction(named: "Select") { model.select(element.item) }
                    .accessibilityAction(named: "Add to Discard Pile") {
                        model.select(element.item)
                        model.stageSelection()
                    }
            }
        }
    }

    private func click(_ point: CGPoint, _ labels: [CosmosLabel], _ geometry: MapGeometry) {
        if model.skipFall() { return }
        guard !model.isMoving else { return }
        if let label = labels.first(where: { $0.button?.contains(point) == true }), let node = layout.elements[label.thing].node {
            model.select(.node(node))
            return model.pile.contains(node) ? model.unstage(node) : model.stage(node)
        }
        guard let thing = labels.first(where: { $0.frame.contains(point) })?.thing ?? layout.element(at: geometry.toLayout(point)) else { return model.select(nil) }
        let item = layout.elements[thing].item
        if let node = layout.elements[thing].node, tree.isExpandable(node) { model.open(item) } else { model.select(item) }
    }

    private func index(of item: MapItem?) -> Int? { item.flatMap { item in layout.elements.firstIndex { $0.item == item } } }

    private func marks(hovered: Int?) -> CosmosMarks {
        let staged = Set(model.pile.items.map(\.node))
        return CosmosMarks(
            hovered: hovered, chosen: index(of: model.selection), staged: Set(layout.elements.indices.filter { layout.elements[$0].node.map(staged.contains) ?? false }),
            spotlight: model.spotlight.flatMap { spotlight in layout.elements.firstIndex { $0.node == spotlight.node || $0.holds(spotlight.node) } }
        )
    }

    private func labels(_ picture: CosmosPicture, size: CGSize, hovered: Int?) -> [CosmosLabel] {
        CosmosLabel.place(on: picture, in: size, chosen: index(of: model.selection), hovered: hovered, metrics: CosmosLabelLayer.metrics)
    }
}

/// The labels in the window's own font.
struct CosmosLabelLayer: View {
    let labels: [CosmosLabel]
    let picture: CosmosPicture
    let staged: Set<Int>

    // Never changed after they are made.
    private nonisolated(unsafe) static let nameFont = NSFont.systemFont(ofSize: 11, weight: .semibold)
    private nonisolated(unsafe) static let sizeFont = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)

    private nonisolated static func width(_ text: String, _ isName: Bool) -> Double {
        (text as NSString).size(withAttributes: [.font: isName ? nameFont : sizeFont]).width.rounded(.up)
    }

    static let metrics = CosmosLabel.Metrics(letter: 6.5, line: 15, width: width) { text, isName, room in
        guard width(text, isName) > room else { return text }
        var characters = Array(text)
        while characters.count > 1, width(String(characters) + "…", isName) > room { characters.removeLast() }
        return String(characters) + "…"
    }

    var body: some View {
        Canvas { context, size in
            for label in labels {
                let color: Color = label.isChosen ? .accentColor : Color(red: 5 / 255, green: 7 / 255, blue: 13 / 255)
                if let tick = label.tick, let row = label.rows.first {
                    var line = Path()
                    line.move(to: CGPoint(x: tick, y: row.frame.midY))
                    line.addLine(to: CGPoint(x: label.frame.minX - 5, y: row.frame.midY))
                    context.stroke(line, with: .color(.white.opacity(0.4)))
                }
                context.fill(Path(roundedRect: label.frame.insetBy(dx: -5, dy: -2), cornerRadius: 5), with: .color(color.opacity(label.isChosen ? 0.94 : label.plate)))
                for row in label.rows {
                    let font = Font(row.isName ? Self.nameFont : Self.sizeFont)
                    context.draw(Text(row.text).font(font).foregroundStyle(.white.opacity(row.isName ? 1 : 0.85)), at: CGPoint(x: row.frame.minX, y: row.frame.midY), anchor: .leading)
                }
                if let button = label.button {
                    context.fill(Path(roundedRect: button.insetBy(dx: 1, dy: 1), cornerRadius: 4), with: .color(.white.opacity(0.25)))
                    let symbol = context.resolve(Image(systemName: staged.contains(label.thing) ? "minus" : "plus"))
                    context.draw(symbol, in: CGRect(x: button.midX - 4, y: staged.contains(label.thing) ? button.midY - 0.8 : button.midY - 4, width: 8, height: staged.contains(label.thing) ? 1.6 : 8))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

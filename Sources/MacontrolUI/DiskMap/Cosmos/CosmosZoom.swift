import Foundation

/// The flight between a picture and the one inside one of its things. Both move as one: what was clicked grows until it
/// fills the view, and its inside is already where its outside was. Coming out is the same way back.
nonisolated struct CosmosZoom: Sendable {
    let outer: CosmosPicture
    let inner: CosmosPicture
    let door: CosmosPicture.Door

    init(outer: CosmosPicture, inner: CosmosPicture, node: Int) {
        (self.outer, self.inner, door) = (outer, inner, outer.door(to: node))
    }

    /// The pixels at `way`: 0 shows the outer picture, 1 the inner one.
    func frame(at way: Double) -> [UInt32] {
        let width = outer.width, height = outer.height, growX = 1 / door.scaleX, growY = 1 / door.scaleY
        // A thing that nearly fills the view already would hardly move, so the flight gets a small push.
        let push = 1 + 0.3 * sin(.pi * way) * Pixel.clamp(1.8 - min(growX, growY), 0, 1)
        // The things come in first, the sky behind them later.
        let things = Pixel.smooth(0.3, 0.72, way), backdrop = Pixel.smooth(0.55, 0.98, way), solid = Pixel.smooth(0.9, 1, way), edge = 1 + (1 - way) * 22

        /// For each pixel along one axis: the outer pixel there, and the inner one, or -1 outside it.
        func axis(_ count: Int, _ grow: Double, at place: Double, inside: Double, scale: Double) -> [(outer: Int, inner: Int)] {
            let zoom = pow(grow, way) * push, still = abs(grow - 1) < 1e-3 ? place : (grow * place - inside) / (grow - 1)
            return (0..<count).map { pixel in
                let position = still + (Double(pixel) + 0.5 - still) / zoom, index = inside + (position - place) / scale
                return (min(max(Int(position.rounded(.down)), 0), count - 1), index >= 0 && index < Double(count) ? Int(index) : -1)
            }
        }
        let columns = axis(width, growX, at: door.x, inside: door.innerX, scale: door.scaleX)
        let rows = axis(height, growY, at: door.y, inside: door.innerY, scale: door.scaleY)
        guard inner.width == width, inner.height == height else { return outer.colors }
        return [UInt32](unsafeUninitializedCapacity: width * height) { pixels, count in
            outer.colors.withUnsafeBufferPointer { outerColors in
                inner.colors.withUnsafeBufferPointer { innerColors in
                    inner.backdrop.withUnsafeBufferPointer { isBackdrop in
                        for y in 0..<height {
                            let row = rows[y]
                            for x in 0..<width {
                                let column = columns[x]
                                var color = outerColors[row.outer * width + column.outer]
                                if row.inner >= 0, column.inner >= 0 {
                                    let index = row.inner * width + column.inner
                                    // A soft frame, so that the inner picture never shows as a rectangle.
                                    let margin = min(column.inner, width - 1 - column.inner, row.inner, height - 1 - row.inner)
                                    let share = (isBackdrop[index] ? backdrop : things) * min(1, Double(margin + 1) / edge + solid)
                                    if share > 0 { color = Pixel.mix(color, innerColors[index], share) }
                                }
                                pixels[y * width + x] = color
                            }
                        }
                    }
                }
            }
            count = width * height
        }
    }
}

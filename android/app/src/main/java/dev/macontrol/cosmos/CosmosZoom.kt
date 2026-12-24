package dev.macontrol.cosmos

import dev.macontrol.core.ScanTree
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

/**
 * The flight between a picture and the one inside one of its things. Both move as one: what was tapped grows until it
 * fills the view, and its inside is already where its outside was. Coming out is the same way back. See CosmosZoom.swift.
 */
class CosmosZoom(val outer: CosmosPicture, val inner: CosmosPicture, node: Int) {
    private val door = outer.door(node)
    private val pixels = IntArray(outer.width * outer.height)

    /** The pixels at `way`: 0 shows the outer picture, 1 the inner one. The array is used again for the next frame. */
    fun frame(way: Double): IntArray {
        val width = outer.width
        val height = outer.height
        if (inner.width != width || inner.height != height) return outer.colors
        val growX = 1 / door.scaleX
        val growY = 1 / door.scaleY
        // A thing that nearly fills the view already would hardly move, so the flight gets a small push.
        val push = 1 + 0.3 * sin(PI * way) * Pixel.clamp(1.8 - min(growX, growY), 0.0, 1.0)
        // The things come in first, the sky behind them later.
        val things = Pixel.smooth(0.3, 0.72, way)
        val sky = Pixel.smooth(0.55, 0.98, way)
        val solid = Pixel.smooth(0.9, 1.0, way)
        val edge = 1 + (1 - way) * 22

        /** For each pixel along one axis: the outer pixel there, then the inner one, or -1 outside it. */
        fun axis(count: Int, grow: Double, place: Double, inside: Double, scale: Double): IntArray {
            val zoom = grow.pow(way) * push
            val still = if (abs(grow - 1) < 1e-3) place else (grow * place - inside) / (grow - 1)
            val result = IntArray(count * 2)
            for (pixel in 0 until count) {
                val position = still + (pixel + 0.5 - still) / zoom
                val index = inside + (position - place) / scale
                result[pixel] = min(max(floor(position).toInt(), 0), count - 1)
                result[count + pixel] = if (index >= 0 && index < count) index.toInt() else -1
            }
            return result
        }
        val columns = axis(width, growX, door.x, door.innerX, door.scaleX)
        val rows = axis(height, growY, door.y, door.innerY, door.scaleY)
        for (y in 0 until height) {
            val outerRow = rows[y]
            val innerRow = rows[height + y]
            for (x in 0 until width) {
                var color = outer.colors[outerRow * width + columns[x]]
                val innerColumn = columns[width + x]
                if (innerRow >= 0 && innerColumn >= 0) {
                    val index = innerRow * width + innerColumn
                    // A soft frame, so that the inner picture never shows as a rectangle.
                    val margin = min(min(innerColumn, width - 1 - innerColumn), min(innerRow, height - 1 - innerRow))
                    val share = (if (inner.backdrop[index]) sky else things) * min(1.0, (margin + 1) / edge + solid)
                    if (share > 0) color = Pixel.mix(color, inner.colors[index], share)
                }
                pixels[y * width + x] = color
            }
        }
        return pixels
    }
}

/** Things that went to the Trash burn out where they stood; then the rest moves together. */
class CosmosFall private constructor(private val before: CosmosPicture, private val after: CosmosPicture, private val gone: Set<Int>) {
    companion object {
        const val SECONDS = 1.1

        /** Null when nothing in the picture is gone. */
        fun between(before: CosmosPicture, after: CosmosPicture, tree: ScanTree): CosmosFall? {
            if (before.width != after.width || before.height != after.height) return null
            val gone = before.things.indices.filter { before.things[it].node >= 0 && tree.isRemoved(before.things[it].node) }.toSet()
            return if (gone.isEmpty()) null else CosmosFall(before, after, gone)
        }
    }

    /** The pixels at a share of the time. */
    fun frame(share: Double): IntArray {
        val next = Pixel.smooth(0.62, 1.0, share)
        val glow = Pixel.smooth(0.0, 0.25, share) * 0.6
        return IntArray(before.colors.size) { index ->
            var color = before.colors[index]
            if (!before.backdrop[index] && before.owners[index].toInt() in gone) {
                val burn = (share - Pixel.random(index % before.width, index / before.width, 9) * 0.45 - 0.12) / 0.2
                color = if (burn < 0) Pixel.mix(color, 0xff8a4a, glow) else if (burn < 1) Pixel.mix(0xffc27a, 0x2a1310, burn) else Pixel.mix(color, 0x0a0c14, 0.8)
            }
            if (next > 0) Pixel.mix(color, after.colors[index], next) else color
        }
    }
}

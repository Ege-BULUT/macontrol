package dev.macontrol.cosmos

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

class Spot(val x: Double, val y: Double)

/** Where the acts of `CosmosFall` play: the picture's pixels, and pens for things that move over it. A port of `CosmosStage.swift`. */
class CosmosStage(val pixels: IntArray, val width: Int, val height: Int) {
    /** A hundredth of the height or the width, whichever is less. */
    val unit = min(height, width) / 100.0

    // Pens

    fun random(a: Int, b: Int = 0, c: Int = 0) = Pixel.random(a, b, c)
    fun smooth(from: Double, to: Double, value: Double) = Pixel.smooth(from, to, value)
    fun mix(a: Int, b: Int, share: Double) = Pixel.mix(a, b, share)

    fun dot(x: Int, y: Int, color: Int, share: Double = 1.0) {
        if (x < 0 || y < 0 || x >= width || y >= height || !(share > 0)) return
        val index = y * width + x
        pixels[index] = if (share >= 1) color else Pixel.mix(pixels[index], color, share)
    }

    /** The whole pixels from `low` to `high` that are in the picture. */
    fun span(low: Double, high: Double, limit: Int): IntRange {
        if (!low.isFinite() || !high.isFinite()) return IntRange.EMPTY
        return Pixel.clamp(ceil(low - 0.5), 0.0, limit.toDouble()).toInt() until Pixel.clamp(floor(high - 0.5) + 1, 0.0, limit.toDouble()).toInt()
    }

    fun rect(x0: Double, y0: Double, x1: Double, y1: Double, color: Int, share: Double = 1.0) {
        for (y in span(y0, y1, height)) for (x in span(x0, x1, width)) dot(x, y, color, share)
    }

    fun disc(x: Double, y: Double, radius: Double, color: Int, share: Double = 1.0) {
        // One pixel is the least that shows.
        if (radius < 0.75) return dot(floor(x).toInt(), floor(y).toInt(), color, share * min(1.0, radius / 0.75))
        for (row in span(y - radius, y + radius, height)) {
            val down = row + 0.5 - y
            val half = sqrt(max(0.0, radius * radius - down * down))
            for (column in span(x - half, x + half, width)) dot(column, row, color, share)
        }
    }

    /** Light that is strongest in the middle. */
    fun glow(x: Double, y: Double, radius: Double, color: Int, strength: Double) {
        if (!(strength > 0) || !(radius > 0)) return
        for (row in span(y - radius, y + radius, height)) for (column in span(x - radius, x + radius, width)) {
            val away = hypot(column + 0.5 - x, row + 0.5 - y) / radius
            if (away < 1) dot(column, row, color, min(1.0, strength * (1 - away) * (1 - away)))
        }
    }

    /** A line with round ends, `from` and `to` thick at its ends. */
    fun line(a: Spot, b: Spot, from: Double, color: Int, share: Double = 1.0, to: Double = from) {
        val dx = b.x - a.x
        val dy = b.y - a.y
        val square = dx * dx + dy * dy
        val most = max(max(from, to), 0.5)
        if (!(square > 0)) return disc(a.x, a.y, from, color, share)
        for (row in span(min(a.y, b.y) - most, max(a.y, b.y) + most, height)) {
            val y = row + 0.5 - a.y
            // Only the part of the row near the line, or a long one would look at the whole picture.
            var low = min(a.x, b.x) - most
            var high = max(a.x, b.x) + most
            if (abs(dy) > 1e-6) {
                val one = a.x + Pixel.clamp((y - most * 1.5) / dy, 0.0, 1.0) * dx
                val other = a.x + Pixel.clamp((y + most * 1.5) / dy, 0.0, 1.0) * dx
                val reach = most * (1 + abs(dx / dy))
                low = max(low, min(one, other) - reach)
                high = min(high, max(one, other) + reach)
            }
            for (column in span(low, high, width)) {
                val x = column + 0.5 - a.x
                val way = Pixel.clamp((x * dx + y * dy) / square, 0.0, 1.0)
                val radius = max(0.5, from + (to - from) * way)
                val u = x - way * dx
                val v = y - way * dy
                if (u * u + v * v <= radius * radius) dot(column, row, color, share)
            }
        }
    }

    fun polygon(points: List<Spot>, color: Int, share: Double = 1.0) {
        for (row in span(points.minOf { it.y }, points.maxOf { it.y }, height)) {
            val y = row + 0.5
            val cuts = ArrayList<Double>()
            for (index in points.indices) {
                val a = points[index]
                val b = points[(index + 1) % points.size]
                if ((a.y <= y) != (b.y <= y)) cuts.add(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
            }
            cuts.sort()
            for (pair in 0 until cuts.size - 1 step 2) for (column in span(cuts[pair], cuts[pair + 1], width)) dot(column, row, color, share)
        }
    }

    /** Everything gets this colour by `share`. */
    fun shade(color: Int, share: Double) {
        if (share > 0) for (index in pixels.indices) pixels[index] = Pixel.mix(pixels[index], color, share)
    }

    // The thing itself

    /**
     * The thing's own pixels at another place: moved, turned and stretched around its middle. `isLight` keeps the brighter
     * pixel, for things in space whose edge is sky. `paint` gives a pixel another colour, or `NONE`.
     */
    inline fun draw(
        target: CosmosTarget, picture: CosmosPicture, x: Double = 0.0, y: Double = 0.0, scaleX: Double = 1.0, scaleY: Double = 1.0, turn: Double = 0.0, isLight: Boolean = false,
        paint: (Int, Int, Int) -> Int = { _, _, color -> color },
    ) {
        if (!(scaleX > 0.01) || !(scaleY > 0.01)) return
        val middleX = target.centerX + x
        val middleY = target.centerY + y
        val cosine = cos(turn)
        val sine = sin(turn)
        val halfX = if (turn == 0.0) target.width / 2 * scaleX else target.radius * 1.5 * max(scaleX, scaleY)
        val halfY = if (turn == 0.0) target.height / 2 * scaleY else halfX
        for (row in span(middleY - halfY, middleY + halfY, height)) for (column in span(middleX - halfX, middleX + halfX, width)) {
            val dx = column + 0.5 - middleX
            val dy = row + 0.5 - middleY
            val fromX = floor(target.centerX + (dx * cosine + dy * sine) / scaleX).toInt()
            val fromY = floor(target.centerY + (dy * cosine - dx * sine) / scaleY).toInt()
            if (fromX !in target.x || fromY !in target.y || picture.owners[fromY * width + fromX].toInt() != target.thing) continue
            var color = paint(fromX, fromY, picture.colors[fromY * width + fromX])
            if (color == NONE) continue
            if (isLight) {
                val old = pixels[row * width + column]
                color = max(old and 0xff0000, color and 0xff0000) or max(old and 0xff00, color and 0xff00) or max(old and 0xff, color and 0xff)
            }
            dot(column, row, color)
        }
    }

    fun play(target: CosmosTarget, time: Double, picture: CosmosPicture) = when (target.act) {
        CosmosAct.PRESS -> press(target, time, picture)
        CosmosAct.MOVERS -> movers(target, time, picture)
        CosmosAct.WRECKERS -> wreckers(target, time, picture)
        CosmosAct.LASER -> laser(target, time, picture)
        CosmosAct.FLEET -> fleet(target, time, picture)
        CosmosAct.MACHINE_MOON -> machineMoon(target, time, picture)
        CosmosAct.VISITOR -> visitor(target, time, picture)
        CosmosAct.CAT -> cat(target, time, picture)
    }

    // Things more than one act needs

    /** Smoke or dust: soft balls that rise and grow. `share` is how much of its life is over. */
    fun dust(x: Double, y: Double, reach: Double, share: Double, color: Int, seed: Int, count: Int = 16) {
        if (!(share > 0) || share >= 1) return
        for (index in 0 until count) {
            val side = random(seed, index, 1) * 2 - 1
            val lift = random(seed, index, 2)
            val size = reach * (0.16 + random(seed, index, 3) * 0.24) * (0.4 + share)
            val tone = mix(color, if (index % 2 == 0) 0xffffff else 0, random(seed, index, 4) * 0.22)
            disc(x + side * reach * (0.35 + share * 0.9), y - lift * reach * share * 0.9 - size * 0.3, size, tone, 0.75 * (1 - share) * min(1.0, share * 8))
        }
    }

    /** Pieces that fly off and, with a floor or not, fall down. */
    fun debris(x: Double, y: Double, speed: Double, time: Double, colors: IntArray, seed: Int, count: Int = 14, gravity: Double = 1.0, floor: Double = Double.POSITIVE_INFINITY, life: Double = 1.1) {
        if (!(time > 0) || time >= life) return
        for (index in 0 until count) {
            val angle = random(seed, index, 5) * 2 * PI
            val fast = speed * (0.35 + random(seed, index, 6))
            val down = y + sin(angle) * fast * time - (if (gravity > 0) fast * 0.6 * time else 0.0) + gravity * speed * 1.9 * time * time
            val size = unit * (0.4 + random(seed, index, 7) * 0.9) * (if (gravity > 0) 1.0 else 1 - time / life)
            disc(x + cos(angle) * fast * time, min(down, floor), size, colors[index % colors.size], 1 - smooth(life * 0.7, life, time))
        }
    }

    /** A star that bursts: a flash, a ring and glowing pieces. `time` counts from the burst. */
    fun burst(x: Double, y: Double, radius: Double, time: Double, color: Int, seed: Int) {
        if (!(time > 0) || time >= 1.5) return
        val grown = 1 - (1 - min(1.0, time / 1.4)).pow(3)
        glow(x, y, radius * (1.2 + grown * 3), mix(0xffffff, color, min(1.0, time * 2)), 1.6 * (1 - smooth(0.1, 1.2, time)))
        val steps = max(24.0, radius * 12).toInt()
        for (step in 0 until steps) {
            val angle = step.toDouble() / steps * 2 * PI
            val reach = radius * (0.6 + grown * 3.2)
            disc(x + cos(angle) * reach, y + sin(angle) * reach * 0.42, max(0.5, unit * 0.5 * (1 - grown)), mix(0xffffff, color, 0.4), 0.9 * (1 - smooth(0.5, 1.4, time)))
        }
        debris(x, y, radius * 2.4, time, intArrayOf(0xffffff, color, mix(color, 0x401008, 0.5)), seed, 46, gravity = 0.0, life = 1.5)
    }

    companion object {
        /** No colour: the pixel stays as it is. */
        const val NONE = -1
    }
}

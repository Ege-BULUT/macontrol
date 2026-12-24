package dev.macontrol.cosmos

import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

/** Colour arithmetic on 0xRRGGBB pixels, and numbers that look random but are the same every time and on every system. */
object Pixel {
    fun mix(a: Int, b: Int, share: Double): Int = channel(a, b, share, 16) or channel(a, b, share, 8) or channel(a, b, share, 0)

    private fun channel(a: Int, b: Int, share: Double, shift: Int): Int {
        val from = ((a shr shift) and 255).toDouble()
        val to = ((b shr shift) and 255).toDouble()
        return min(max(from + (to - from) * share + 0.5, 0.0), 255.0).toInt() shl shift
    }

    fun ramp(stops: IntArray, share: Double): Int {
        val position = clamp(share, 0.0, 1.0) * (stops.size - 1)
        val index = min(stops.size - 2, position.toInt())
        return mix(stops[index], stops[index + 1], position - index)
    }

    fun clamp(value: Double, low: Double, high: Double) = max(low, min(high, value))

    /** 0 before `from`, 1 after `to`, and an S curve between them. */
    fun smooth(from: Double, to: Double, value: Double): Double {
        val share = clamp((value - from) / (to - from), 0.0, 1.0)
        return share * share * (3 - 2 * share)
    }

    /** 0..<1 from three whole numbers. */
    fun random(a: Int, b: Int = 0, c: Int = 0): Double {
        var hash = a * 374_761_393 + b * 668_265_263 + c * 1_440_662_683
        hash = (hash xor (hash ushr 13)) * 1_274_126_177
        hash = (hash xor (hash ushr 15)) * 1_103_515_245
        return ((hash xor (hash ushr 16)).toLong() and 0xFFFFFFFFL).toDouble() / 4_294_967_296.0
    }

    fun noise(x: Double, y: Double, seed: Int): Double {
        val column = floor(x)
        val row = floor(y)
        var u = x - column
        var v = y - row
        u = u * u * (3 - 2 * u)
        v = v * v * (3 - 2 * v)
        val i = column.toInt()
        val j = row.toInt()
        val a = random(i, j, seed)
        val b = random(i + 1, j, seed)
        val c = random(i, j + 1, seed)
        val d = random(i + 1, j + 1, seed)
        return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v
    }

    /** Three layers of noise: large shapes with smaller ones on them. */
    fun clouds(x: Double, y: Double, seed: Int): Double =
        noise(x, y, seed) * 0.56 + noise(x * 2.1, y * 2.1, seed + 11) * 0.29 + noise(x * 4.3, y * 4.3, seed + 23) * 0.15

    fun seed(text: String): Int {
        var hash = 7
        var index = 0
        while (index < text.length) {
            val point = text.codePointAt(index)
            hash = hash * 31 + point
            index += Character.charCount(point)
        }
        return hash and 0xFFFFFF
    }
}

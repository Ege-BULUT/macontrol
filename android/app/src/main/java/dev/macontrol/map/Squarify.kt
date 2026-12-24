package dev.macontrol.map

import dev.macontrol.core.Area
import kotlin.math.max
import kotlin.math.min

/**
 * Squarified treemap (Bruls, Huizing, van Wijk 2000): rows along the shorter side, each row grown while its worst aspect
 * ratio improves. Areas are exactly proportional to `values`.
 */
object Squarify {
    /** `values` sorted largest first; returns one area per value, in the same order. */
    fun areas(values: List<Double>, bounds: Area): List<Area> {
        val total = values.sum()
        if (!(total > 0) || bounds.width <= 0 || bounds.height <= 0) return values.map { Area(bounds.x, bounds.y, 0.0, 0.0) }
        val areas = DoubleArray(values.size) { values[it] / total * bounds.width * bounds.height }
        val result = ArrayList<Area>(values.size)
        var rest = bounds
        var start = 0
        while (start < areas.size) {
            val side = min(rest.width, rest.height)
            var end = start + 1
            var row = areas[start]
            while (end < areas.size && worst(areas[start], areas[end], row + areas[end], side) <= worst(areas[start], areas[end - 1], row, side)) {
                row += areas[end]
                end++
            }
            val isLast = end == areas.size
            val horizontal = rest.width >= rest.height
            // The last row takes whatever is left, so rounding never leaves a sliver or an overflow.
            val thickness = if (isLast) (if (horizontal) rest.width else rest.height) else if (row > 0) row / side else 0.0
            var offset = 0.0
            for (index in start until end) {
                val length = if (row > 0) areas[index] / row * side else 0.0
                result.add(if (horizontal) Area(rest.x, rest.y + offset, thickness, length) else Area(rest.x + offset, rest.y, length, thickness))
                offset += length
            }
            rest = if (horizontal) Area(rest.x + thickness, rest.y, max(0.0, rest.width - thickness), rest.height)
            else Area(rest.x, rest.y + thickness, rest.width, max(0.0, rest.height - thickness))
            start = end
        }
        return result
    }

    /** The row's worst aspect ratio if its items are laid along `side`. Sorted, so its ends are its extremes. */
    private fun worst(largest: Double, smallest: Double, row: Double, side: Double): Double {
        if (row <= 0 || side <= 0 || smallest <= 0) return Double.POSITIVE_INFINITY
        val sideSquared = side * side
        val rowSquared = row * row
        return max(sideSquared * largest / rowSquared, rowSquared / (sideSquared * smallest))
    }
}

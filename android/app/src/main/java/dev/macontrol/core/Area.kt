package dev.macontrol.core

/** A rectangle in doubles, so that the maps come out the same as on the Mac. The far edges are not part of it. */
data class Area(val x: Double, val y: Double, val width: Double, val height: Double) {
    val maxX get() = x + width
    val maxY get() = y + height
    val midX get() = x + width / 2
    val midY get() = y + height / 2

    fun contains(px: Double, py: Double) = px >= x && px < maxX && py >= y && py < maxY
    fun grown(dx: Double, dy: Double) = Area(x - dx, y - dy, width + 2 * dx, height + 2 * dy)
    fun intersects(other: Area) = x < other.maxX && other.x < maxX && y < other.maxY && other.y < maxY
    fun moved(dx: Double, dy: Double) = Area(x + dx, y + dy, width, height)

    fun toward(other: Area, way: Double) = Area(
        x + (other.x - x) * way, y + (other.y - y) * way, width + (other.width - width) * way, height + (other.height - height) * way,
    )

    companion object { val ZERO = Area(0.0, 0.0, 0.0, 0.0) }
}

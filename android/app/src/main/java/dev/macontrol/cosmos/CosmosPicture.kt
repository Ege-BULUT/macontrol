package dev.macontrol.cosmos

import dev.macontrol.core.ScanTree
import kotlin.math.max
import kotlin.math.min

/** How close the Cosmos view stands to a folder. Every folder is exactly one step closer than the one around it. */
enum class CosmosScale(val title: String) {
    UNIVERSE("Universe"), GALAXY("Galaxy"), STAR_SYSTEM("Star system"), PLANET("Planet"), CONTINENT("Continent"), COUNTRY("Country"),
    CITY("City"), NEIGHBOURHOOD("Neighbourhood"), BUILDING("Building"), FLOOR("Floor"), FLAT("Flat"), ROOM("Room");

    /** Below a room there are only rooms. */
    fun closer(steps: Int) = entries.getOrElse(ordinal + steps) { ROOM }

    companion object {
        /** A whole storage is a universe; a small folder starts among the houses, so its few levels still end in a room. */
        fun start(tree: ScanTree): CosmosScale =
            if ((0 until tree.count).any { tree.isExpandable(it) && tree.depth(it) >= 5 }) UNIVERSE else NEIGHBOURHOOD
    }
}

/** One thing in a picture: a file, a folder, or the many small ones together (`node` is -1). */
class CosmosThing(val node: Int, val members: List<Int>, val name: String, val bytes: Long, val isFolder: Boolean, val seed: Int)

/** A folder drawn as a place: small coloured pixels, and which thing each of them belongs to. See `Cosmos.swift`. */
class CosmosPicture(
    val width: Int, val height: Int, val scale: CosmosScale, val start: CosmosScale, val things: List<CosmosThing>,
    /** 0xRRGGBB, row by row. */
    val colors: IntArray,
    /** Index in `things`, or -1. */
    val owners: ShortArray,
    /** Sky, sea and ground, which a zoom brings in after the things on them. */
    val backdrop: BooleanArray,
    val tags: List<Tag>, val doors: List<Door>,
) {
    /** Where a name goes, in pixels. */
    class Tag(
        val thing: Int, val x: Double, val y: Double, val width: Double, val isCentered: Boolean = false,
        /** The name lies on the thing itself, which is `height` high, and is left out when it has no room there. */
        val isOnThing: Boolean = false, val height: Double? = null, val hasPlate: Boolean = false, val isOneLine: Boolean = false,
        val wraps: Boolean = false,
        /** A line leads from here to the name. */
        val tick: Double? = null,
        /** The size is shown up here instead of under the name. */
        val sizeY: Double? = null,
    )

    /**
     * The way from a thing in this picture to the picture inside it: `x`, `y` here is `innerX`, `innerY` there, which is
     * drawn `scaleX` by `scaleY` as large here. The camera flies through it.
     */
    class Door(val thing: Int, val x: Double, val y: Double, val innerX: Double, val innerY: Double, val scaleX: Double, val scaleY: Double)

    /** Things here have edges of their own to outline; elsewhere a selection gets corner marks. */
    val hasOutlines get() = scale == CosmosScale.PLANET || scale == CosmosScale.CONTINENT || scale >= CosmosScale.NEIGHBOURHOOD

    /** The door to a folder. One that is only part of the "smaller items" is entered where they are. */
    fun door(node: Int): Door {
        val index = things.indexOfFirst { it.node == node }
        doors.firstOrNull { it.thing == index }?.let { return it }
        val tag = tags.firstOrNull { it.thing == if (index >= 0) index else things.size - 1 }
        val x = width / 2.0
        val y = height / 2.0
        return Door(index, tag?.x ?: x, tag?.y ?: y, x, y, 0.07, 0.07)
    }

    /** The thing at a pixel, or the nearest one within a few pixels, so that small ones can be hit. */
    fun thing(x: Int, y: Int, reach: Int = 3): Int? {
        for (radius in 0..reach) {
            var best = -1
            var least = Int.MAX_VALUE
            for (row in max(0, y - radius)..min(height - 1, y + radius)) for (column in max(0, x - radius)..min(width - 1, x + radius)) {
                val owner = owners[row * width + column].toInt()
                val distance = (column - x) * (column - x) + (row - y) * (row - y)
                if (owner >= 0 && distance < least) { best = owner; least = distance }
            }
            if (best >= 0) return best
        }
        return null
    }

    /** Left, top, right and bottom pixel of a thing. */
    fun bounds(thing: Int): IntArray? {
        val box = intArrayOf(width, height, -1, -1)
        for (y in 0 until height) for (x in 0 until width) if (owners[y * width + x].toInt() == thing) {
            box[0] = min(box[0], x); box[1] = min(box[1], y); box[2] = max(box[2], x); box[3] = max(box[3], y)
        }
        return if (box[2] < 0) null else box
    }

    fun isEdge(x: Int, y: Int): Boolean {
        val owner = owners[y * width + x]
        return x == 0 || y == 0 || x == width - 1 || y == height - 1 || owners[y * width + x - 1] != owner || owners[y * width + x + 1] != owner ||
            owners[(y - 1) * width + x] != owner || owners[(y + 1) * width + x] != owner
    }
}

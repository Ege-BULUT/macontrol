package dev.macontrol.map

import dev.macontrol.core.Area
import dev.macontrol.core.ScanTree
import dev.macontrol.cosmos.CosmosPainter
import dev.macontrol.cosmos.CosmosPicture
import dev.macontrol.cosmos.Pixel
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

enum class MapStyle(val title: String) { SUNBURST("Sunburst"), TREEMAP("Treemap"), COSMOS("Cosmos") }

/** One drawn element: a node, or (`node` -1) the children of `parent` that are too small to draw one by one. */
class MapElement(
    val node: Int, val members: List<Int>, val parent: Int, val bytes: Long, /** 0 for the children of the focus. */ val depth: Int,
    /** Palette slot of the top-level branch; -1 for "smaller items". */
    val branch: Int,
    /** Sunburst: angles in radians, clockwise from 12 o'clock. */
    val start: Double = 0.0, val end: Double = 0.0,
    /** Treemap: where it is, in the layout's own units. */
    val tile: Area = Area.ZERO,
) {
    /** Elements laid out inside this one. */
    var children: IntRange = IntRange.EMPTY

    fun holds(node: Int) = this.node == node || this.node < 0 && node in members
}

/** Everything a layout depends on, in dp. */
data class LayoutKey(val version: Int, val focus: Int, val style: MapStyle, val width: Int, val height: Int, val density: Double) {
    fun isSameView(other: LayoutKey) = copy(focus = other.focus) == other
}

/** A laid-out map: elements in breadth-first order, each parent's children in one block. See MapLayout.swift. */
class MapLayout(val key: LayoutKey, val elements: List<MapElement>, val topLevel: IntRange, val rings: Int, val picture: CosmosPicture? = null) {
    val ringWidth get() = (1 - HOLE) / max(rings, 1)
    val radius get() = max(0.0, min(key.width, key.height) / 2.0 - 8)

    fun ringInner(depth: Int) = HOLE + depth * ringWidth

    /** The deepest element at a point in dp. */
    fun element(x: Double, y: Double): Int? {
        picture?.let { return it.thing((x * it.width / key.width).toInt(), (y * it.height / key.height).toInt(), 5) }
        val distance = distance(x, y)
        var angle = atan2(x - key.width / 2.0, key.height / 2.0 - y)
        if (angle < 0) angle += 2 * PI
        var candidates = topLevel
        var found: Int? = null
        while (true) {
            val hit = candidates.firstOrNull {
                val element = elements[it]
                if (key.style == MapStyle.TREEMAP) element.tile.contains(x, y) else angle >= element.start && angle < element.end && distance >= ringInner(element.depth)
            } ?: break
            found = hit
            candidates = elements[hit].children
        }
        // Past the outermost drawn ring of this branch is empty space.
        return if (found != null && key.style == MapStyle.SUNBURST && distance >= ringInner(elements[found].depth + 1)) null else found
    }

    /** From the middle, 1 at the chart's edge. */
    private fun distance(x: Double, y: Double) = if (radius > 0) hypot(x - key.width / 2.0, y - key.height / 2.0) / radius else Double.POSITIVE_INFINITY
    fun isInCenter(x: Double, y: Double) = key.style == MapStyle.SUNBURST && distance(x, y) < HOLE

    /** What to read out: the folder's own children. */
    fun index(node: Int): Int? = topLevel.firstOrNull { elements[it].holds(node) }

    companion object {
        /** Share of the chart radius left empty in the middle of a sunburst. */
        const val HOLE = 0.22
        private const val MAX_DEPTH = 6
        /** Fewer than on the Mac: on a phone's screen two more rings make every ring too thin for a finger. */
        private const val RINGS = 4
        /** A wedge narrower than this, in device pixels along its outer edge, joins "smaller items". */
        private const val LEAST_WEDGE = 4.0
        private const val LEAST_TILE = 100.0
        const val HEADER = 16.0
        const val INSET = 2.0
        /** dp per pixel of a Cosmos picture. */
        const val PIXEL = 2

        fun build(tree: ScanTree, key: LayoutKey): MapLayout = when (key.style) {
            MapStyle.SUNBURST -> sunburst(tree, key)
            MapStyle.TREEMAP -> treemap(tree, key)
            MapStyle.COSMOS -> cosmos(tree, key)
        }

        private fun empty(key: LayoutKey) = MapLayout(key, emptyList(), IntRange.EMPTY, 0)

        private fun cosmos(tree: ScanTree, key: LayoutKey): MapLayout {
            // Too low for a skyline, as in a small window beside another app.
            if (key.width < 80 || key.height < 80) return empty(key)
            val picture = CosmosPainter.picture(tree, key.focus, key.width / PIXEL, key.height / PIXEL, 8 / PIXEL, 16 / PIXEL)
            val count = picture.things.size
            val elements = picture.things.mapIndexed { index, thing ->
                MapElement(thing.node, thing.members, key.focus, thing.bytes, 0, if (thing.node < 0) -1 else MapPalette.slot(index, count))
            }
            return MapLayout(key, elements, elements.indices, 0, picture)
        }

        private class Pending(val element: Int, val node: Int, val depth: Int, val branch: Int, val start: Double, val span: Double, val area: Area)

        private fun sunburst(tree: ScanTree, key: LayoutKey): MapLayout {
            val radius = empty(key).radius
            if (tree.size(key.focus) <= 0 || radius <= 0) return empty(key)
            val elements = ArrayList<MapElement>()
            val queue = arrayListOf(Pending(-1, key.focus, 0, -1, 0.0, 2 * PI, Area.ZERO))
            var top = IntRange.EMPTY
            var deepest = 0
            var next = 0
            while (next < queue.size) {
                val at = queue[next++]
                val total = tree.size(at.node).toDouble()
                // Thresholds use the thinnest ring the layout could have, so a wedge kept here stays visible.
                val least = LEAST_WEDGE / (radius * (HOLE + (at.depth + 1) * (1 - HOLE) / RINGS) * key.density)
                val children = tree.sortedChildren(at.node)
                val cut = children.indexOfFirst { at.span * tree.size(it) / total < least }.let { if (it < 0) children.size else it }
                val first = elements.size
                var sum = 0L
                for (offset in 0 until cut) {
                    val child = children[offset]
                    val bytes = tree.size(child)
                    val branch = if (at.branch >= 0) at.branch else MapPalette.slot(offset, cut)
                    val start = at.start + at.span * sum / total
                    sum += bytes
                    val end = at.start + at.span * sum / total
                    elements.add(MapElement(child, emptyList(), at.node, bytes, at.depth, branch, start, end))
                    if (at.depth + 1 < RINGS && bytes > 0 && tree.isExpandable(child)) queue.add(Pending(elements.size - 1, child, at.depth + 1, branch, start, end - start, Area.ZERO))
                }
                val rest = children.drop(cut)
                if (rest.isNotEmpty()) {
                    val bytes = rest.sumOf { tree.size(it) }
                    elements.add(MapElement(-1, rest, at.node, bytes, at.depth, -1, at.start + at.span * sum / total, at.start + at.span * (sum + bytes) / total))
                }
                if (elements.size > first) deepest = max(deepest, at.depth)
                if (at.element < 0) top = first until elements.size else elements[at.element].children = first until elements.size
            }
            return MapLayout(key, elements, top, if (elements.isEmpty()) 0 else deepest + 1)
        }

        private fun treemap(tree: ScanTree, key: LayoutKey): MapLayout {
            if (tree.size(key.focus) <= 0 || key.width <= 0 || key.height <= 0) return empty(key)
            val least = LEAST_TILE / (key.density * key.density)
            val elements = ArrayList<MapElement>()
            val queue = arrayListOf(Pending(-1, key.focus, 0, -1, 0.0, 0.0, Area(0.0, 0.0, key.width.toDouble(), key.height.toDouble())))
            var top = IntRange.EMPTY
            var next = 0
            while (next < queue.size) {
                val at = queue[next++]
                val total = tree.size(at.node)
                val area = at.area.width * at.area.height
                val children = tree.sortedChildren(at.node)
                val cut = children.indexOfFirst { area * tree.size(it) / total < least }.let { if (it < 0) children.size else it }
                // Node, branch and bytes. -1 is the smaller items. -2 is the folder's own bytes: an undrawn gap, so that
                // every drawn tile keeps exact proportions.
                val entries = children.take(cut).mapIndexedTo(ArrayList()) { offset, child -> Triple(child, if (at.branch >= 0) at.branch else MapPalette.slot(offset, cut), tree.size(child)) }
                val rest = children.drop(cut)
                if (rest.isNotEmpty()) entries.add(Triple(-1, -1, rest.sumOf { tree.size(it) }))
                val sum = entries.sumOf { it.third }
                if (sum < total) entries.add(Triple(-2, -1, total - sum))
                entries.sortByDescending { it.third }
                val first = elements.size
                for ((entry, tile) in entries.zip(Squarify.areas(entries.map { it.third.toDouble() }, at.area))) {
                    val (node, branch, bytes) = entry
                    if (node == -2) continue
                    elements.add(MapElement(node, if (node < 0) rest else emptyList(), at.node, bytes, at.depth, branch, tile = tile))
                    if (node >= 0 && at.depth + 1 < MAX_DEPTH && bytes > 0 && tree.isExpandable(node) && tile.width >= 48 && tile.height >= 40) {
                        queue.add(Pending(elements.size - 1, node, at.depth + 1, branch, 0.0, 0.0, content(tile)))
                    }
                }
                if (at.element < 0) top = first until elements.size else elements[at.element].children = first until elements.size
            }
            return MapLayout(key, elements, top, 0)
        }

        /** Where a tile's own children are. */
        fun content(tile: Area) = Area(tile.x + INSET, tile.y + HEADER, max(1.0, tile.width - 2 * INSET), max(1.0, tile.height - HEADER - INSET))
    }
}

/** One hue per top-level branch, fading toward the background with depth. The same colours as on the Mac (F-0049). */
object MapPalette {
    private val BRANCHES = intArrayOf(0x0A84FF, 0xD77D00, 0x40C8E0, 0xFF3778, 0xFFD60A, 0x823C96, 0xE1C891, 0xC81E3C)
    private const val SMALLER = 0x98989D

    /** The ring closes on itself, so a last child that would wrap onto the first one's colour takes the next slot. */
    fun slot(index: Int, count: Int): Int {
        val slot = index % BRANCHES.size
        return if (index == count - 1 && index > 0 && slot == 0) 1 else slot
    }

    fun color(branch: Int, depth: Int, isDark: Boolean): Int =
        Pixel.mix(if (branch < 0) SMALLER else BRANCHES[branch % BRANCHES.size], if (isDark) 0x1E1E20 else 0xFFFFFF, min(depth * 0.1, 0.5))

    fun prefersDarkText(color: Int) = 0.2126 * (color shr 16 and 255) + 0.7152 * (color shr 8 and 255) + 0.0722 * (color and 255) > 150
}

/**
 * The way from one folder to another, through every folder between them: out to the one that holds both, then in. Going in
 * and coming out are the same trip played both ways, and a trip can start in the middle of another one. See MapMotion.swift.
 */
class MapTrip(from: Position, val goal: Int, tree: ScanTree) {
    /** At `inner` when `way` is 1; on the way from `outer`, which holds it, otherwise. */
    class Position(val outer: Int, val inner: Int, val way: Double) {
        companion object { fun at(node: Int) = Position(node, node, 1.0) }
    }

    private class Leg(val outer: Int, val inner: Int, val from: Double, val to: Double)

    private val legs = ArrayList<Leg>()
    private val length: Double
    /** Seconds. */
    val duration: Double

    init {
        val path = tree.path(goal)
        var place = from.inner
        if (from.outer != from.inner) {
            val goesIn = from.inner in path
            legs.add(Leg(from.outer, from.inner, from.way, if (goesIn) 1.0 else 0.0))
            if (!goesIn) place = from.outer
        }
        while (place !in path) {
            val parent = tree.parent(place)
            legs.add(Leg(parent, place, 1.0, 0.0))
            place = parent
        }
        for (node in path.drop(path.indexOf(place) + 1)) {
            legs.add(Leg(place, node, 0.0, 1.0))
            place = node
        }
        length = legs.sumOf { abs(it.to - it.from) }
        duration = if (length == 0.0) 0.0 else min(2.0, 0.4 + 0.32 * length)
    }

    val folders get() = legs.flatMap { listOf(it.outer, it.inner) }.toSet()

    fun position(seconds: Double): Position {
        val share = if (duration > 0) seconds / duration else 1.0
        if (share >= 1) return Position.at(goal)
        // Slow at both ends.
        val eased = if (share < 0.5) 4 * max(share, 0.0).pow(3) else 1 - (2 - 2 * share).pow(3) / 2
        var left = eased * length
        for (leg in legs) {
            val distance = abs(leg.to - leg.from)
            if (left <= distance) return Position(leg.outer, leg.inner, leg.from + (leg.to - leg.from) * (if (distance > 0) left / distance else 1.0))
            left -= distance
        }
        return Position.at(goal)
    }
}

/**
 * Where a layout's elements are while the camera is between two folders. The inner layout starts exactly on the piece of
 * the outer one that was tapped, and that piece grows until it fills the view.
 */
class MapCamera(
    private val ringWidth: Double,
    /** Sunburst: the angles that fill the circle, and how many rings have moved into the hole. */
    private val viewStart: Double = 0.0, private val viewEnd: Double = 2 * PI, private val shift: Double = 0.0,
    /** Angles of this layout, before the view's, are shares of this part of the outer circle. */
    private val partStart: Double = 0.0, private val partEnd: Double = 2 * PI,
    /** Treemap: `from` in the layout is drawn at `to`. */
    private val from: Area = UNIT, private val to: Area = UNIT, val opacity: Double = 1.0,
) {
    /** Start, end, inner and outer radius of a wedge; null when none of it is in view. */
    fun wedge(element: MapElement): DoubleArray? {
        val start = turned(element.start)
        val end = turned(element.end)
        val inner = radius(element.depth - shift)
        val outer = radius(element.depth + 1 - shift)
        return if (end - start > 1e-6 && outer - inner > 1e-6) doubleArrayOf(start, end, inner, outer) else null
    }

    private fun turned(angle: Double): Double {
        val outer = partStart + angle / (2 * PI) * (partEnd - partStart)
        return Pixel.clamp((outer - viewStart) / max(viewEnd - viewStart, 1e-12), 0.0, 1.0) * 2 * PI
    }

    private fun radius(ring: Double) = if (ring < 0) MapLayout.HOLE * max(0.0, 1 + ring) else min(1.0, MapLayout.HOLE + ring * ringWidth)

    fun tile(area: Area): Area {
        val scaleX = to.width / from.width
        val scaleY = to.height / from.height
        return Area(to.x + (area.x - from.x) * scaleX, to.y + (area.y - from.y) * scaleY, area.width * scaleX, area.height * scaleY)
    }

    companion object {
        private val UNIT = Area(0.0, 0.0, 1.0, 1.0)
        fun still(layout: MapLayout) = MapCamera(layout.ringWidth)

        fun between(outer: MapLayout, inner: MapLayout, way: Double): Pair<MapCamera, MapCamera> {
            fun mid(a: Double, b: Double) = a + (b - a) * way
            // The folder you enter ends in the hole of the sunburst, which is empty when you are there.
            val outerOpacity = 1 - Pixel.smooth(0.7, 1.0, way)
            val innerOpacity = Pixel.smooth(0.1, 0.7, way)
            val width = mid(outer.ringWidth, inner.ringWidth)
            val folder = outer.index(inner.key.focus)?.let { outer.elements[it] } ?: return MapCamera(width, opacity = outerOpacity) to MapCamera(width, opacity = innerOpacity)
            if (outer.key.style == MapStyle.SUNBURST) {
                val start = mid(0.0, folder.start)
                val end = mid(2 * PI, folder.end)
                return MapCamera(width, start, end, way, opacity = outerOpacity) to MapCamera(width, start, end, way - 1, folder.start, folder.end, opacity = innerOpacity)
            }
            val full = Area(0.0, 0.0, outer.key.width.toDouble(), outer.key.height.toDouble())
            return MapCamera(width, from = folder.tile, to = folder.tile.toward(full, way), opacity = outerOpacity) to
                MapCamera(width, from = full, to = MapLayout.content(folder.tile).toward(full, way), opacity = innerOpacity)
        }
    }
}

package dev.macontrol.cosmos

import dev.macontrol.core.Area
import dev.macontrol.core.ScanTree
import dev.macontrol.map.Squarify
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

class Circle(val x: Double, val y: Double, val radius: Double)

/** Where a building stands on its street. */
class Plot(val x: Int, val width: Int, val height: Int)

/**
 * Draws a folder as a place. What a thing looks like from outside is the same drawing as its inside, only smaller, so
 * going in shows what was clicked. A port of `CosmosPainter.swift` line by line: `CosmosTest` compares the pixels.
 */
class CosmosPainter private constructor(
    val tree: ScanTree, val width: Int, val height: Int,
    /** The width of a letter and the height of a line of text, in pixels. */
    val letter: Int, val line: Int,
) {
    val start = CosmosScale.start(tree)
    val colors = IntArray(width * height)
    val owners = ShortArray(width * height) { -1 }
    val backdrop = BooleanArray(width * height) { true }
    val tags = ArrayList<CosmosPicture.Tag>()
    val doors = ArrayList<CosmosPicture.Door>()

    enum class Arrangement { UNIVERSE, GALAXY, SYSTEM, COUNTRY, TOWN, FLOORS, ROOMS }

    private val thingsMemo = HashMap<Int, List<CosmosThing>>()
    private val circlesMemo = HashMap<Pair<Arrangement, Int>, List<Circle>>()
    private val areasMemo = HashMap<Pair<Arrangement, Int>, List<Area>>()
    private val floorsMemo = HashMap<Int, List<Double>>()
    internal val worlds = HashMap<Pair<Int, Int>, CosmosWorld>()
    internal val streets = HashMap<Int, List<Plot>>()

    companion object {
        const val MOST_THINGS = 12

        fun picture(tree: ScanTree, node: Int, width: Int, height: Int, letter: Int, line: Int): CosmosPicture {
            val painter = CosmosPainter(tree, max(width, 16), max(height, 16), letter, line)
            val scale = painter.start.closer(tree.depth(node))
            painter.draw(node, scale)
            return CosmosPicture(
                painter.width, painter.height, scale, painter.start, painter.things(node), painter.colors, painter.owners, painter.backdrop,
                painter.tags, painter.doors,
            )
        }
    }

    private fun draw(node: Int, scale: CosmosScale) {
        if (things(node).isEmpty()) return drawSpace(3, 0x1a2a52, 0x4a2440)
        when (scale) {
            CosmosScale.UNIVERSE -> drawUniverse(node)
            CosmosScale.GALAXY -> drawGalaxy(node)
            CosmosScale.STAR_SYSTEM -> drawSystem(node)
            CosmosScale.PLANET -> drawPlanet(node)
            CosmosScale.CONTINENT -> drawContinent(node)
            CosmosScale.COUNTRY -> drawCountry(node)
            CosmosScale.CITY -> drawCity(node)
            CosmosScale.NEIGHBOURHOOD -> drawNeighbourhood(node)
            CosmosScale.BUILDING -> drawBuilding(node)
            else -> drawInside(node, scale)
        }
    }

    // Pens

    fun mix(a: Int, b: Int, share: Double) = Pixel.mix(a, b, share)
    fun random(a: Int, b: Int = 0, c: Int = 0) = Pixel.random(a, b, c)
    fun clouds(x: Double, y: Double, seed: Int) = Pixel.clouds(x, y, seed)
    fun clamp(value: Double, low: Double, high: Double) = Pixel.clamp(value, low, high)
    /** Halves go up, also below zero. */
    fun whole(value: Double) = kotlin.math.floor(value + 0.5).toInt()
    fun floor(value: Double) = kotlin.math.floor(value).toInt()
    fun ceil(value: Double) = kotlin.math.ceil(value).toInt()

    fun dot(x: Int, y: Int, color: Int, owner: Int? = null) {
        if (x < 0 || y < 0 || x >= width || y >= height) return
        val index = y * width + x
        colors[index] = color
        backdrop[index] = false
        if (owner != null) owners[index] = owner.toShort()
    }

    fun dot(x: Double, y: Double, color: Int, owner: Int? = null) = dot(whole(x), whole(y), color, owner)

    fun tint(x: Int, y: Int, color: Int, share: Double, owner: Int? = null) {
        if (x < 0 || y < 0 || x >= width || y >= height || !(share > 0)) return
        val index = y * width + x
        colors[index] = Pixel.mix(colors[index], color, min(1.0, share))
        // A weak glow comes in with the sky, or it would be a dark ring around the light on the way in.
        if (share > 0.45) backdrop[index] = false
        if (owner != null) owners[index] = owner.toShort()
    }

    fun tint(x: Double, y: Double, color: Int, share: Double, owner: Int? = null) = tint(whole(x), whole(y), color, share, owner)

    fun fill(x: Int, y: Int, width: Int, height: Int, color: Int, owner: Int? = null) {
        for (row in y until y + height) for (column in x until x + width) dot(column, row, color, owner)
    }

    fun stroke(x0: Double, y0: Double, x1: Double, y1: Double, color: Int, share: Double = 1.0, dash: Int = 0) {
        val steps = max(1, whole(max(abs(x1 - x0), abs(y1 - y0))))
        for (step in 0..steps) {
            if (dash != 0 && step % (dash * 2) >= dash) continue
            val way = step.toDouble() / steps
            tint(x0 + (x1 - x0) * way, y0 + (y1 - y0) * way, color, share)
        }
    }

    /** Every whole pixel position from `middle - reach` to `middle + reach`, inside the picture. */
    fun span(middle: Double, reach: Double, limit: Int): IntRange = max(0, floor(middle - reach))..min(limit - 1, floor(middle + reach))

    /** Makes a round place belong to a thing, so that it can be hit between its pixels. */
    fun claim(circle: Circle, owner: Int) {
        for (y in span(circle.y, circle.radius, height)) for (x in span(circle.x, circle.radius, width)) {
            val dx = x - circle.x
            val dy = y - circle.y
            if (dx * dx + dy * dy <= circle.radius * circle.radius) owners[y * width + x] = owner.toShort()
        }
    }

    fun addDoor(thing: Int, x: Double, y: Double, innerX: Double, innerY: Double, scaleX: Double, scaleY: Double = scaleX) {
        doors.add(CosmosPicture.Door(thing, x, y, innerX, innerY, scaleX, scaleY))
    }

    val midX = width / 2.0
    val midY = height / 2.0

    // What a folder holds

    fun depth(node: Int) = tree.depth(node)
    fun seed(node: Int) = Pixel.seed(tree.name(node) + depth(node))
    fun parent(node: Int) = tree.parent(node).let { if (it < 0) node else it }

    /** A folder's biggest things, and one more for all the small ones. */
    fun things(node: Int): List<CosmosThing> = thingsMemo.getOrPut(node) {
        if (node != 0 && !tree.isExpandable(node)) return@getOrPut emptyList()
        val children = tree.children(node).sortedWith { a, b -> if (tree.size(a) != tree.size(b)) tree.size(b).compareTo(tree.size(a)) else a.compareTo(b) }
        val total = max(tree.size(node).toDouble(), 1.0)
        val depth = depth(node) + 1
        var count = min(children.indexOfFirst { tree.size(it) == 0L }.let { if (it < 0) children.size else it }, MOST_THINGS)
        while (count > 1 && tree.size(children[count - 1]) / total < 0.0008) count--
        val things = children.take(count).mapTo(ArrayList()) {
            CosmosThing(it, emptyList(), tree.name(it), tree.size(it), tree.isExpandable(it), Pixel.seed(tree.name(it) + depth))
        }
        val rest = children.drop(count)
        val bytes = rest.sumOf { tree.size(it) }
        if (bytes > 0) things.add(CosmosThing(-1, rest, smallerItems(rest.size), bytes, false, 7))
        things
    }

    /** Which of its parent's things a folder is. One of the small ones stands where they do. */
    fun index(node: Int, parent: Int): Int {
        val things = things(parent)
        return things.indexOfFirst { it.node == node }.let { if (it < 0) max(0, things.size - 1) else it }
    }

    // Places for them

    fun circles(arrangement: Arrangement, node: Int, make: () -> List<Circle>): List<Circle> = circlesMemo[arrangement to node] ?: make().also { circlesMemo[arrangement to node] = it }
    fun areas(arrangement: Arrangement, node: Int, make: () -> List<Area>): List<Area> = areasMemo[arrangement to node] ?: make().also { areasMemo[arrangement to node] = it }
    fun floors(node: Int, make: () -> List<Double>): List<Double> = floorsMemo[node] ?: make().also { floorsMemo[node] = it }

    val frame get() = Area(0.0, 0.0, width.toDouble(), height.toDouble())

    /**
     * Circles as big as their share, each with room for a name below it. The biggest goes first, near the middle; the rest
     * find room around it. `hole` keeps the middle free for a sun, `most` is the largest radius.
     */
    fun pack(things: List<CosmosThing>, box: Area, hole: Double = 0.0, most: Double = 0.42, fits: ((Double, Double, Double) -> Boolean)? = null): List<Circle> {
        val first = things.firstOrNull() ?: return emptyList()
        val count = things.size
        val letters = (line * 2).toDouble()
        val biggest = first.bytes.toDouble()
        val left = box.x
        val top = box.y
        val right = box.maxX
        val bottom = box.maxY
        val across = box.width
        val down = box.height
        val centerX = left + across / 2
        val centerY = top + down / 2
        val names = DoubleArray(count) { (max(8, min(things[it].name.length, 16)) * letter).toDouble() / 2 + 1 }
        val startX = left + across * (if (hole > 0 || count == 1) 0.5 else 0.38)
        val startY = top + (down - letters) * 0.48
        // Sunflower order: from the middle outwards, all around.
        val spotX = DoubleArray(520)
        val spotY = DoubleArray(520)
        for (step in 0 until 520) {
            val angle = step * 2.39996 + (count + first.seed % 7).toDouble()
            val way = sqrt(step.toDouble() / 520)
            spotX[step] = startX + cos(angle) * way * across * 0.62
            spotY[step] = startY + sin(angle) * way * (down - letters) * 0.58
        }
        var size = min(across * 0.8, down) * most
        while (size > 1.4) {
            val placed = ArrayList<Circle>()
            for (index in 0 until count) {
                val radius = max(2.4, size * sqrt(things[index].bytes / biggest))
                val name = names[index]
                val half = max(radius, min(name, across / 2 - 1))
                val spot = (0 until 520).firstOrNull { spot ->
                    val x = spotX[spot]
                    val y = spotY[spot]
                    if (x - half < left + 1 || x + half > right - 1 || y - radius < top + 1 || y + radius + letters > bottom) return@firstOrNull false
                    if (fits != null && !fits(x, y, radius)) return@firstOrNull false
                    if (hole > 0) {
                        val dx = x - centerX
                        val dy = y - centerY
                        if (dx * dx + dy * dy < (radius + hole) * (radius + hole)) return@firstOrNull false
                        if (abs(dx) < name + hole && y + radius < centerY + hole && y + radius + letters > centerY - hole) return@firstOrNull false
                    }
                    val label = y + radius
                    placed.indices.none { other ->
                        val circle = placed[other]
                        val dx = abs(x - circle.x)
                        val dy = y - circle.y
                        val otherLabel = circle.y + circle.radius
                        dx * dx + dy * dy < (radius + circle.radius + 1.6) * (radius + circle.radius + 1.6) ||
                            dx < name + names[other] && abs(label - otherLabel) < letters ||
                            dx < name + circle.radius && label < otherLabel && label + letters > circle.y - circle.radius ||
                            dx < names[other] + radius && otherLabel < label && otherLabel + letters > y - radius
                    }
                } ?: break
                placed.add(Circle(spotX[spot], spotY[spot], radius))
            }
            if (placed.size == count) return placed
            size *= 0.93
        }
        if (fits != null) return pack(things, box, hole, most)
        val rows = (count + 3) / 4
        return List(count) { Circle(left + across * (it % 4 + 0.5) / 4, top + down * (it / 4 + 0.5) / rows, 2.4) }
    }

    /** Squarified areas in the order given, which need not be by size. */
    fun areas(values: List<Double>, box: Area): List<Area> {
        val order = values.indices.sortedWith { a, b -> if (values[a] != values[b]) values[b].compareTo(values[a]) else a.compareTo(b) }
        val result = arrayOfNulls<Area>(values.size)
        Squarify.areas(order.map { values[it] }, box).forEachIndexed { index, area -> result[order[index]] = area }
        return result.map { it!! }
    }
}

fun smallerItems(count: Int) = if (count == 1) "1 smaller item" else "$count smaller items"

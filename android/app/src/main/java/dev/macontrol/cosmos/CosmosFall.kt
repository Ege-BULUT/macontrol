package dev.macontrol.cosmos

import dev.macontrol.core.ScanTree
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min

/** How a thing leaves the Cosmos view: each scale has its own way. A port of `CosmosFall.swift`; `CosmosTest` compares the frames. */
enum class CosmosAct(val seconds: Double) {
    PRESS(1.7), MOVERS(4.1), WRECKERS(6.0), LASER(5.6), FLEET(5.0), MACHINE_MOON(5.2), VISITOR(5.6), CAT(2.6);

    companion object {
        /** `scale` is the picture's, and the thing is one step closer. */
        fun of(thing: CosmosThing, scale: CosmosScale) = when (scale) {
            CosmosScale.UNIVERSE -> if (thing.isFolder) CAT else MACHINE_MOON
            CosmosScale.GALAXY -> if (thing.isFolder) VISITOR else MACHINE_MOON
            CosmosScale.STAR_SYSTEM -> FLEET
            CosmosScale.PLANET, CosmosScale.CONTINENT, CosmosScale.COUNTRY, CosmosScale.CITY -> LASER
            CosmosScale.NEIGHBOURHOOD -> WRECKERS
            CosmosScale.BUILDING, CosmosScale.FLOOR, CosmosScale.FLAT -> MOVERS
            CosmosScale.ROOM -> PRESS
        }
    }
}

/** A thing on its way out, or one that moves aside. The ranges are its pixels, both ends included. */
class CosmosTarget(val thing: Int, val act: CosmosAct, val x: IntRange, val y: IntRange, val delay: Double, val seed: Int) {
    val width = (x.last - x.first + 1).toDouble()
    val height = (y.last - y.first + 1).toDouble()
    val centerX = x.first + width / 2
    val centerY = y.first + height / 2
    val radius = max(width, height) / 2
}

/** Things that went to the Trash leave, each in the way of its scale; then the rest shares the room they left. */
class CosmosFall(before: CosmosPicture, private val after: CosmosPicture, gone: List<Int>, seed: Int) {
    companion object {
        /** So many get an act of their own. The rest burns out while they play. */
        private const val MOST_TARGETS = 3
        private const val SETTLING = 0.8

        /** Null when nothing in the picture is gone. */
        fun between(before: CosmosPicture, after: CosmosPicture, tree: ScanTree, seed: Int): CosmosFall? {
            if (before.width != after.width || before.height != after.height) return null
            val gone = before.things.indices.filter { before.things[it].node >= 0 && tree.isRemoved(before.things[it].node) }
            return if (gone.isEmpty()) null else CosmosFall(before, after, gone, seed)
        }
    }

    private val before = dressed(before, gone)
    private val width = before.width
    private val places = bounds(this.before)
    // The things are sorted by size, so the biggest ones get the acts.
    val targets = gone.take(MOST_TARGETS).mapIndexedNotNull { index, thing -> target(thing, this.before, places, seed, index * 0.3) }
    private val acts = targets.maxOfOrNull { it.delay + it.act.seconds } ?: 0.6
    private val burning = gone.toSet() - targets.map { it.thing }.toSet()
    private val isGone = BooleanArray(before.things.size) { it in gone }
    private val cleared = clear(this.before)

    /** Where the things that stay were and will be, inside a house. */
    private val moves = if (before.scale < CosmosScale.BUILDING) emptyList() else {
        val next = bounds(after)
        before.things.indices.mapNotNull { index ->
            val match = after.things.indexOfFirst { it.node == before.things[index].node }
            if (isGone[index] || match < 0) return@mapNotNull null
            val from = target(index, this.before, places, seed) ?: return@mapNotNull null
            from to (target(match, after, next, seed) ?: return@mapNotNull null)
        }
    }
    val seconds = acts + SETTLING

    private fun target(thing: Int, picture: CosmosPicture, places: Array<IntArray?>, seed: Int, delay: Double = 0.0) = places[thing]?.let {
        CosmosTarget(thing, CosmosAct.of(picture.things[thing], picture.scale), it[0]..it[1], it[2]..it[3], delay, seed + thing * 31)
    }

    /** Left, right, top and bottom of every thing, both ends included. */
    private fun bounds(picture: CosmosPicture): Array<IntArray?> {
        val bounds = arrayOfNulls<IntArray>(picture.things.size)
        for (index in picture.owners.indices) {
            val owner = picture.owners[index].toInt()
            if (owner !in bounds.indices) continue
            val x = index % picture.width
            val y = index / picture.width
            val old = bounds[owner]
            if (old == null) { bounds[owner] = intArrayOf(x, x, y, y); continue }
            old[0] = min(old[0], x)
            old[1] = max(old[1], x)
            old[3] = y
        }
        return bounds
    }

    /** The picture where things also own the trees and masts on a building's roof, and the air around a planet. */
    private fun dressed(picture: CosmosPicture, gone: List<Int>): CosmosPicture {
        val isTown = picture.scale == CosmosScale.NEIGHBOURHOOD
        if (!isTown && picture.scale != CosmosScale.STAR_SYSTEM) return picture
        val owners = picture.owners.copyOf()
        val width = picture.width
        val places = bounds(picture)
        for (thing in gone) {
            val (left, right, top, bottom) = places[thing] ?: continue
            if (!isTown) {
                val radius = max(right - left + 1, bottom - top + 1) / 2.0
                val reach = radius + max(2.0, radius * 0.2)
                val middleX = (left + right) / 2.0
                val middleY = (top + bottom) / 2.0
                for (y in max(0, (middleY - reach).toInt())..min(picture.height - 1, (middleY + reach).toInt())) {
                    for (x in max(0, (middleX - reach).toInt())..min(width - 1, (middleX + reach).toInt())) {
                        if (owners[y * width + x] < 0 && hypot(x - middleX, y - middleY) < reach) owners[y * width + x] = thing.toShort()
                    }
                }
                continue
            }
            val rows = max(0, top - 14)..bottom
            val edge = ArrayDeque<Int>()
            for (y in rows) for (x in left..right) if (owners[y * width + x].toInt() == thing) edge.add(y * width + x)
            while (edge.isNotEmpty()) {
                val at = edge.removeLast()
                // Also corner to corner: a tree stands on its trunk.
                for (dy in -1..1) for (dx in -1..1) {
                    val x = at % width + dx
                    val y = at / width + dy
                    if (dy == 1 && dx != 0 || x !in left..right || y !in rows) continue
                    val index = y * width + x
                    if (owners[index] >= 0 || picture.backdrop[index]) continue
                    owners[index] = thing.toShort()
                    edge.add(index)
                }
            }
        }
        return CosmosPicture(width, picture.height, picture.scale, picture.start, picture.things, picture.colors, owners, picture.backdrop, picture.tags, picture.doors)
    }

    /** What is behind the things that go: what is around them, mirrored at their edge from all four sides. */
    private fun clear(picture: CosmosPicture): IntArray {
        val colors = picture.colors.copyOf()
        val height = picture.height
        fun isHole(index: Int) = picture.owners[index] >= 0 && isGone[picture.owners[index].toInt()]
        if (picture.scale == CosmosScale.NEIGHBOURHOOD) {
            for (y in 0 until height) {
                val row = y * width until (y + 1) * width
                if (row.none(::isHole)) continue
                // The sky has one colour in every row, but for stars and far houses.
                val sky = row.filter { picture.backdrop[it] && picture.owners[it] < 0 }.map { picture.colors[it] }.sortedBy { it and 0xff00 }
                for (index in row) if (isHole(index)) colors[index] = if (sky.isEmpty()) 0x10131c else sky[sky.size / 2]
            }
            return colors
        }
        val isMap = picture.scale > CosmosScale.STAR_SYSTEM && picture.scale < CosmosScale.BUILDING

        /** How many steps from every pixel to the next free one, or -1. */
        fun steps(dx: Int, dy: Int): IntArray {
            val steps = IntArray(colors.size) { -1 }
            for (place in steps.indices) {
                val index = if (dx + dy < 0) place else steps.size - 1 - place
                if (picture.owners[index] < 0) { steps[index] = 0; continue }
                val x = index % width + dx
                val y = index / width + dy
                if (x < 0 || y < 0 || x >= width || y >= height || steps[y * width + x] < 0) continue
                steps[index] = steps[y * width + x] + 1
            }
            return steps
        }
        val directions = listOf(-1 to 0, 1 to 0, 0 to -1, 0 to 1)
        val ways = directions.map { steps(it.first, it.second) }
        val found = IntArray(4)
        val weights = DoubleArray(4)
        for (index in colors.indices) {
            if (!isHole(index)) continue
            val x = index % width
            val y = index / width
            var count = 0
            for (way in 0 until 4) {
                val step = ways[way][index]
                if (step <= 0) continue
                val (dx, dy) = directions[way]
                val mirrorX = x + dx * (2 * step - 1)
                val mirrorY = y + dy * (2 * step - 1)
                val isInside = mirrorX >= 0 && mirrorY >= 0 && mirrorX < width && mirrorY < height
                val mirror = mirrorY * width + mirrorX
                found[count] = picture.colors[if (isInside && picture.owners[mirror] < 0) mirror else (y + dy * step) * width + x + dx * step]
                weights[count++] = 1.0 / step
            }
            if (count == 0) { colors[index] = 0x10131c; continue }
            var color = found[0]
            if (isMap) {
                // The ground keeps its grain: one of the four, the near ones more often.
                var pick = Pixel.random(x, y, 41) * (0 until count).sumOf { weights[it] }
                for (source in 0 until count) { pick -= weights[source]; if (pick <= 0) { color = found[source]; break } }
            } else {
                var sum = weights[0]
                for (source in 1 until count) { sum += weights[source]; color = Pixel.mix(color, found[source], weights[source] / sum) }
            }
            colors[index] = color
        }
        return colors
    }

    /** The pixels so many seconds after the start. */
    fun frame(time: Double): IntArray {
        if (time <= 0) return before.colors
        if (time >= seconds) return after.colors
        val stage = CosmosStage(cleared.copyOf(), width, before.height)
        if (time >= acts) {
            settle(Pixel.smooth(0.0, 1.0, (time - acts) / SETTLING), stage)
            return stage.pixels
        }
        if (burning.isNotEmpty() && time < 0.9) burn(time / 0.9, stage)
        // What has not begun yet still stands, and behind everything that moves.
        for (target in targets) if (time < target.delay) stage.draw(target, before)
        for (target in targets) if (time >= target.delay && time < target.delay + target.act.seconds) stage.play(target, time - target.delay, before)
        return stage.pixels
    }

    private fun burn(share: Double, stage: CosmosStage) {
        for (index in before.colors.indices) {
            if (before.backdrop[index] || before.owners[index].toInt() !in burning) continue
            val burn = (share - Pixel.random(index % width, index / width, 9) * 0.6) / 0.35
            if (burn < 1) stage.pixels[index] = if (burn < 0) before.colors[index] else Pixel.mix(0xffc27a, 0x2a1310, burn)
        }
    }

    /** The neighbours take the room that is free now. In a house they grow into it. */
    private fun settle(way: Double, stage: CosmosStage) {
        if (moves.isEmpty()) {
            for (index in stage.pixels.indices) stage.pixels[index] = Pixel.mix(cleared[index], after.colors[index], way)
            return
        }
        // Bare wall, wherever nothing stands while they move.
        val bare = targets.firstOrNull()?.let { cleared[it.centerY.toInt() * width + it.centerX.toInt()] } ?: 0x2a2622
        val arrived = moves.map { it.second.thing }.toSet()
        for (index in stage.pixels.indices) {
            val owner = before.owners[index].toInt()
            stage.pixels[index] = Pixel.mix(if (owner < 0 || isGone[owner]) cleared[index] else bare, if (after.owners[index].toInt() in arrived) bare else after.colors[index], way)
        }
        fun between(a: Int, b: Int) = Math.round(a + (b - a) * way).toInt()
        for ((from, to) in moves) {
            val left = between(from.x.first, to.x.first)
            val right = max(left, between(from.x.last, to.x.last))
            val top = between(from.y.first, to.y.first)
            val bottom = max(top, between(from.y.last, to.y.last))
            for (y in top..bottom) for (x in left..right) {
                val across = (x - left + 0.5) / (right - left + 1)
                val down = (y - top + 0.5) / (bottom - top + 1)
                val old = (from.y.first + (down * from.height).toInt()) * width + from.x.first + (across * from.width).toInt()
                val new = (to.y.first + (down * to.height).toInt()) * width + to.x.first + (across * to.width).toInt()
                // A thing is not always a rectangle.
                if (after.owners[new].toInt() == to.thing || way < 0.5 && before.owners[old].toInt() == from.thing) stage.pixels[y * width + x] = Pixel.mix(before.colors[old], after.colors[new], way)
            }
        }
    }
}

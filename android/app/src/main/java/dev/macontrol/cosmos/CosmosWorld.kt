package dev.macontrol.cosmos

import dev.macontrol.core.Area
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * One planet as a flat map: which piece of land belongs to which folder, down to the countries. The globe, the continent
 * and the country scenes all ask it, so a coast stays the same coast from orbit down to the beach. See CosmosWorld.swift.
 */
class CosmosWorld(val seed: Int, val lands: List<Area>, /** Per land; empty for a file. */ val countries: List<List<Area>>) {
    class Look(val sea: Int, val shore: Int, val land: IntArray, val air: Int, val dot: Int)
    /** `country` is -1 on land without countries; `inland` is how far from the coast, below 0 in the sea. */
    class Ground(val land: Int, var country: Int, val inland: Double)

    val look = look(seed)

    companion object {
        const val WIDTH = 170.0
        const val HEIGHT = 100.0
        private val LOOKS = listOf(
            Look(0x1c5684, 0x3f92b8, intArrayOf(0x5f9d5a, 0x3f7f55, 0xc4a262, 0x8fa257, 0xa3b3a6, 0xb27350), 0x79c0ff, 0x6fb0d8),
            Look(0x1d6b66, 0x4bb09a, intArrayOf(0x86a24c, 0x4d8a4a, 0xd0b366, 0x6f9a5a, 0xb4bd8a, 0x9a7a4a), 0x86f0d0, 0x63c9a8),
            Look(0x5a2f28, 0x8f4f3a, intArrayOf(0xc98a58, 0xb5714e, 0xd9a870, 0xa3604a, 0xcfa184, 0x8f5a48), 0xffb08a, 0xd98a62),
            Look(0x3a6f9a, 0x7fb8d8, intArrayOf(0xdfeaf0, 0xc2d6e2, 0xa9c2cf, 0xe9f0f2, 0x93aebd, 0xb9cdd0), 0xd6f0ff, 0xc4e2f0),
            Look(0x2a2f5c, 0x5a62a8, intArrayOf(0x7f8a5a, 0x5f7a68, 0xa8926a, 0x8a7a6a, 0x6a8a7a, 0xb09a7a), 0xa8b4ff, 0x9aa4d8),
        )
        private val ORDER = intArrayOf(0, 1, 2, 0, 3, 4, 0)
        fun look(seed: Int) = LOOKS[ORDER[seed % 7]]
    }

    /** Zooming in (`detail` 1 and 2) only adds smaller bends. */
    fun ground(x: Double, y: Double, detail: Int): Ground? {
        var dx = (Pixel.clouds(x / 17, y / 17, seed) - 0.5) * 19
        var dy = (Pixel.clouds(x / 17 + 40, y / 17, seed + 3) - 0.5) * 17
        if (detail > 0) {
            dx += (Pixel.clouds(x / 2.7, y / 2.7, seed + 5) - 0.5) * 2.3
            dy += (Pixel.clouds(x / 2.7 + 9, y / 2.7, seed + 6) - 0.5) * 2.3
        }
        if (detail > 1) {
            dx += (Pixel.clouds(x / 0.6, y / 0.6, seed + 8) - 0.5) * 0.5
            dy += (Pixel.clouds(x / 0.6 + 9, y / 0.6, seed + 9) - 0.5) * 0.5
        }
        val px = Pixel.clamp(x + dx, 0.001, WIDTH - 0.001)
        val py = Pixel.clamp(y + dy, 0.001, HEIGHT - 0.001)
        val land = lands.indexOfFirst { it.contains(px, py) }
        if (land < 0) return null
        val box = lands[land]
        val short = min(box.width, box.height)
        // A rounded box with a ragged edge.
        val u = abs(x + dx - box.x - box.width / 2) / (box.width / 2)
        val v = abs(y + dy - box.y - box.height / 2) / (box.height / 2)
        val ragged = 0.035 + 0.42 * max(0.0, Pixel.clouds(x * 3.4 / short + (seed % 50).toDouble(), y * 3.4 / short, seed + 8) - 0.44)
        val inland = (1 - sqrt(sqrt(u * u * u * u + v * v * v * v))) * short / 2 - short * ragged
        val ground = Ground(land, -1, inland)
        if (inland > 0 && countries[land].isNotEmpty()) {
            val bend = short / 9 * 1.6
            val cx = Pixel.clamp(px + (Pixel.clouds(x / 3.6, y / 3.6, seed + 21) - 0.5) * bend, box.x + 0.001, box.x + box.width - 0.001)
            val cy = Pixel.clamp(py + (Pixel.clouds(x / 3.6 + 7, y / 3.6, seed + 22) - 0.5) * bend, box.y + 0.001, box.y + box.height - 0.001)
            ground.country = countries[land].indexOfFirst { it.contains(cx, cy) }
        }
        return ground
    }

    fun climate(land: Int, country: Int): Int {
        val color = look.land[(seed + land) % 6]
        return if (country < 0) color else Pixel.mix(color, look.land[(seed + land + country * 2 + 1) % 6], 0.55)
    }

    fun color(x: Double, y: Double, ground: Ground?, detail: Int): Int {
        val isClose = detail > 0
        if (ground == null || !(ground.inland > 0))
            return Pixel.mix(look.shore, look.sea, Pixel.clamp((if (ground != null) -ground.inland else 3.0) * (if (isClose) 1.5 else 0.8), 0.0, 1.0))
        val base = climate(ground.land, ground.country)
        val hills = Pixel.clouds(x / 8, y / 8, seed + ground.land * 9)
        val bushes = if (isClose) Pixel.clouds(x / 1.5, y / 1.5, seed + 4) else 0.5
        var color = Pixel.mix(base, Pixel.mix(base, 0x1f3a2c, 0.55), Pixel.clamp((0.56 - hills) * 2.4 + (0.5 - bushes) * 1.2, 0.0, 0.8))
        if (hills > 0.6) color = Pixel.mix(color, 0xa39a8a, Pixel.clamp((hills - 0.6) * 5, 0.0, 0.75))
        if (hills > 0.69) color = Pixel.mix(color, 0xf0f4f5, Pixel.clamp((hills - 0.69) * 18, 0.0, 0.9))
        if (isClose && bushes < 0.24) color = Pixel.mix(look.shore, look.sea, 0.3)
        if (ground.inland < (if (isClose) 0.35 else 1.0)) color = Pixel.mix(color, 0xead9a4, 0.5)
        return color
    }
}

// Planet, continent and country.

/** A part of a world's map, fitted to the picture. */
private class View(area: Area, painter: CosmosPainter, near: Double = 1.0) {
    val scale = near * min(painter.width * 0.84 / area.width, painter.height * 0.86 / area.height)
    val x = area.midX
    val y = area.midY
}

private const val NEAR = 1.35
/** How much wider than its circle on the map a town is. */
private const val TOWN_REACH = 2.3
private val RINGS = listOf(1.24 to 0.45, 1.33 to 0.7, 1.42 to 0.35)

internal val CosmosPainter.globeRadius get() = min(height * 0.475, width * 0.36)

/** Land for each thing by its share, but never so little that it can't be seen. */
private fun shares(things: List<CosmosThing>): List<Double> {
    val least = things.fold(0.0) { sum, thing -> sum + thing.bytes.toDouble() } * min(0.06, 0.5 / max(things.size, 1))
    return things.map { max(it.bytes.toDouble(), least) }
}

/** `visited` takes the place of the small things' land when it is one of them. */
private fun CosmosPainter.world(node: Int, visited: Int = -1): CosmosWorld = worlds[node to visited] ?: run {
    val things = things(node)
    val lands = areas(shares(things), Area(0.0, 0.0, CosmosWorld.WIDTH, CosmosWorld.HEIGHT))
    val stranger = if (visited < 0 || things.any { it.node == visited }) -1 else index(visited, node)
    val countries = things.indices.map { land ->
        val inner = if (land == stranger) visited else if (things[land].isFolder) things[land].node else -1
        if (inner < 0) emptyList() else areas(shares(things(inner)), lands[land])
    }
    CosmosWorld(seed(node), lands, countries).also { worlds[node to visited] = it }
}

/** The flat map as a disc. */
private fun discX(x: Double, y: Double): Double { val v = y / CosmosWorld.HEIGHT * 2 - 1; return (x / CosmosWorld.WIDTH * 2 - 1) * sqrt(1 - v * v / 2) }
private fun discY(x: Double, y: Double): Double { val u = x / CosmosWorld.WIDTH * 2 - 1; return (y / CosmosWorld.HEIGHT * 2 - 1) * sqrt(1 - u * u / 2) }

internal fun CosmosPainter.drawGlobe(x: Double, y: Double, radius: Double, node: Int, owner: Int?) {
    val world = world(node)
    val root = 2 * sqrt(2.0)
    val isLarge = radius > 14
    val hasRing = random(world.seed, 5) < 0.3 && radius > 3
    fun drawRing(inFront: Boolean) {
        for (step in 0 until ceil(radius * 20)) {
            val angle = step / (radius * 20) * 6.283
            if (sin(angle) > 0 != inFront || step >= radius * 20) continue
            for ((reach, share) in RINGS) tint(x + cos(angle) * radius * reach, y + sin(angle) * radius * reach * 0.2 + cos(angle) * radius * 0.16, 0xe3d2ab, share)
        }
    }
    if (hasRing) drawRing(false)
    for (row in span(y, radius + 3, height)) for (column in span(x, radius + 3, width)) {
        val nx = (column - x) / radius
        val ny = (row - y) / radius
        val square = nx * nx + ny * ny
        if (square > 1) {
            val away = (sqrt(square) - 1) * radius
            val air = if (isLarge) 3.4 else 1.2
            if (away < air) tint(column, row, world.look.air, 0.46 * (1 - away / air) * clamp(0.75 - nx * 0.7 - ny * 0.3, 0.1, 1.0))
            continue
        }
        val a = nx * nx - ny * ny
        val u = 0.5 * sqrt(max(0.0, 2 + a + root * nx)) - 0.5 * sqrt(max(0.0, 2 + a - root * nx))
        val v = 0.5 * sqrt(max(0.0, 2 - a + root * ny)) - 0.5 * sqrt(max(0.0, 2 - a - root * ny))
        val mapX = (u + 1) * CosmosWorld.WIDTH / 2
        val mapY = (v + 1) * CosmosWorld.HEIGHT / 2
        val ground = world.ground(mapX, mapY, 0)
        var color = world.color(mapX, mapY, ground, 0)
        if (abs(v) > 0.93) color = mix(color, 0xeef4f6, 0.8)
        val cloud = clouds(mapX / 17 + (world.seed % 9).toDouble(), mapY / 7, world.seed + 31)
        if (cloud > 0.64) color = mix(color, 0xf8fbfc, clamp((cloud - 0.64) * 5, 0.0, 0.42))
        val light = clamp(0.26 + (-nx * 0.6 - ny * 0.4 + sqrt(1 - square) * 0.62) * 0.86, 0.1, 1.1)
        color = if (light > 1) mix(color, 0xffffff, light - 1) else mix(0x04070f, color, light)
        val land = if (ground != null && ground.inland > 0) ground.land else null
        tint(column, row, color, if (square > 0.95) 0.78 else 1.0, owner ?: land)
    }
    if (hasRing) drawRing(true)
}

internal fun CosmosPainter.drawPlanet(node: Int) {
    val radius = globeRadius
    val world = world(node)
    drawSpace(seed(node), 0x162547, 0x2a2f52)
    drawGlobe(midX, midY, radius, node, null)
    things(node).forEachIndexed { index, thing ->
        val land = world.lands[index]
        val x = midX + discX(land.midX, land.midY) * radius
        val y = midY + discY(land.midX, land.midY) * radius
        if (thing.isFolder) {
            for ((country, area) in things(thing.node).zip(world.countries[index])) {
                if (!country.isFolder) continue
                val lx = midX + discX(area.midX, area.midY) * radius
                val ly = midY + discY(area.midX, area.midY) * radius
                dot(lx, ly, 0xffe2a0, index)
                tint(lx + 1, ly, 0xffd07a, 0.6)
                tint(lx - 1, ly, 0xffd07a, 0.35)
            }
            val inner = View(land, this).scale
            addDoor(index, x, y, midX, midY, radius * 2 / CosmosWorld.WIDTH * 0.86 / inner, min(0.9, radius * 2 / CosmosWorld.HEIGHT * 0.86 / inner))
        }
        tags.add(CosmosPicture.Tag(
            index, x, y - line, land.width / CosmosWorld.WIDTH * 2 * radius * 0.8, isCentered = true, isOnThing = true,
            height = land.height / CosmosWorld.HEIGHT * 2 * radius * 0.8,
        ))
    }
}

/** The land a continent stands on, and the piece of it a country has. */
private fun CosmosPainter.land(node: Int) = world(parent(node), node).lands[index(node, parent(node))]
private fun CosmosPainter.country(node: Int): Area {
    val continent = parent(node)
    val planet = parent(continent)
    return world(planet, continent).countries[index(continent, planet)][index(node, continent)]
}

/** The towns of a country, all of them on its own ground. */
private fun CosmosPainter.inCountry(node: Int): List<Circle> = circles(CosmosPainter.Arrangement.COUNTRY, node) {
    val area = country(node)
    val view = View(area, this, NEAR)
    val continent = parent(node)
    val planet = parent(continent)
    val world = world(planet, continent)
    val land = index(continent, planet)
    val country = index(node, continent)
    val across = min(width - 4.0, area.width * view.scale)
    val down = min(height - 4.0, area.height * view.scale)
    pack(things(node), Area((width - across) / 2, (height - down) / 2, across, down), most = 0.36) { x, y, radius ->
        SIDES.all { side ->
            val ground = world.ground(view.x + (x + side * radius - midX) / view.scale, view.y + (y + radius * 0.4 - midY) / view.scale, 1)
            ground != null && ground.inland >= 0.2 && ground.land == land && ground.country == country
        }
    }
}
private val SIDES = doubleArrayOf(-0.8, 0.0, 0.8)

private const val FAR = -2
private const val OWN = -1

/** The map from above, with borders. Land that isn't part of the folder is dimmed. `region` is FAR, OWN or a thing. */
private fun CosmosPainter.drawMap(world: CosmosWorld, view: View, night: Double, region: (CosmosWorld.Ground) -> Int) {
    val detail = if (view.scale > 9) 2 else 1
    val borders = IntArray(width * height)
    for (y in 0 until height) for (x in 0 until width) {
        val mapX = view.x + (x - midX) / view.scale
        val mapY = view.y + (y - midY) / view.scale
        val isOff = mapX < -9 || mapY < -9 || mapX >= CosmosWorld.WIDTH + 9 || mapY >= CosmosWorld.HEIGHT + 9
        val ground = if (isOff) null else world.ground(mapX, mapY, detail)
        var color = world.color(mapX, mapY, ground, detail)
        val index = y * width + x
        val chance = random(x, y, 3)
        if (ground != null && ground.inland > 0) {
            if (chance < 0.07) color = mix(color, 0x1c3524, 0.25)
            val place = region(ground)
            if (place == FAR) color = mix(color, 0x0d1524, 0.45) else backdrop[index] = false
            if (place >= 0) owners[index] = place.toShort()
            borders[index] = ground.land * 64 + ground.country + 2
        } else if (chance < 0.02) {
            color = mix(color, 0xcfe8f0, 0.35)
        }
        colors[index] = mix(color, 0x141b3a, night)
    }
    for (y in 0 until height - 1) for (x in 0 until width - 1) {
        val index = y * width + x
        val here = borders[index]
        val right = borders[index + 1]
        val below = borders[index + width]
        if (here != 0 && (right != 0 && right != here || below != 0 && below != here)) colors[index] = mix(colors[index], 0x1b140c, if ((x + y) % 4 < 3) 0.55 else 0.2)
    }
}

private val MOUNTAIN = arrayOf(
    intArrayOf(0, -2, 0xf2f5f6), intArrayOf(-1, -1, 0xa79f91), intArrayOf(0, -1, 0xc7c0b2), intArrayOf(1, -1, 0x6f685c), intArrayOf(-2, 0, 0x968e80),
    intArrayOf(-1, 0, 0xa79f91), intArrayOf(0, 0, 0x8b8375), intArrayOf(1, 0, 0x6f685c), intArrayOf(2, 0, 0x5c564b),
)
private val TREE = arrayOf(intArrayOf(0, -1, 0x3d7d4f), intArrayOf(-1, 0, 0x2c5f3e), intArrayOf(0, 0, 0x2c5f3e), intArrayOf(1, 0, 0x2c5f3e))

/** Mountains and trees, only where they have ground on all sides. */
private fun CosmosPainter.drawPeaks(seed: Int, count: Int) {
    for (index in 0 until count) {
        val x = whole(random(seed, index) * width)
        val y = whole(random(seed, index, 9) * height)
        if (x < 3 || y < 3 || x + 3 >= width || y >= height) continue
        val owner = owners[y * width + x]
        if (owner < 0 || owners[y * width + x - 3] != owner || owners[y * width + x + 3] != owner || owners[(y - 3) * width + x] != owner) continue
        for ((dx, dy, color) in if (index % 2 == 1) MOUNTAIN else TREE) dot(x + dx, y + dy, color, owner.toInt())
    }
}

internal fun CosmosPainter.drawContinent(node: Int) {
    val planet = parent(node)
    val world = world(planet, node)
    val own = index(node, planet)
    val view = View(land(node), this)
    drawMap(world, view, 0.06) { if (it.land == own && it.country >= 0) it.country else FAR }
    drawPeaks(seed(node), 90)
    things(node).forEachIndexed { index, thing ->
        val area = world.countries[own][index]
        val x = midX + (area.midX - view.x) * view.scale
        val y = midY + (area.midY - view.y) * view.scale
        if (thing.isFolder) {
            val scale = view.scale / View(area, this, NEAR).scale
            for ((town, place) in things(thing.node).zip(inCountry(thing.node))) {
                val tx = x + (place.x - midX) * scale
                val ty = y + (place.y - midY) * scale
                if (town.isFolder) drawTown(tx, ty, scale * place.radius * TOWN_REACH / width, town.node, index)
                else drawAlone(town, tx, ty, place.radius * scale, index, height * 0.13 * scale)
            }
            addDoor(index, x, y, midX, midY, scale)
        }
        tags.add(CosmosPicture.Tag(
            index, x, y - area.height * view.scale * 0.5 + 2, area.width * view.scale * 0.8, isCentered = true, isOnThing = true, height = area.height * view.scale,
        ))
    }
}

internal fun CosmosPainter.drawCountry(node: Int) {
    val continent = parent(node)
    val planet = parent(continent)
    val world = world(planet, continent)
    val land = index(continent, planet)
    val own = index(node, continent)
    drawMap(world, View(country(node), this, NEAR), 0.14) { if (it.land == land && (it.country == own || it.country < 0)) OWN else FAR }
    val places = inCountry(node)
    for ((start, end) in roads(places)) {
        val from = places[end]
        val to = places[start]
        val bendX = (from.x + to.x) / 2 + (random(start, end) - 0.5) * 8
        val bendY = (from.y + to.y) / 2 + (random(end, start) - 0.5) * 8
        for ((x0, y0, x1, y1) in listOf(doubleArrayOf(from.x, from.y, bendX, bendY), doubleArrayOf(bendX, bendY, to.x, to.y))) {
            stroke(x0, y0 + from.radius * 0.5 + 1, x1, y1 + 1, 0x20261f, 0.4)
            stroke(x0, y0 + from.radius * 0.5, x1, y1, 0xd8cfae, 0.75)
        }
    }
    things(node).forEachIndexed { index, thing ->
        val place = places[index]
        if (thing.isFolder) {
            val scale = place.radius * TOWN_REACH / width
            drawTown(place.x, place.y, scale, thing.node, index)
            addDoor(index, place.x, place.y, midX, midY, scale)
        } else {
            drawAlone(thing, place.x, place.y, place.radius, index, height * 0.13)
        }
        claim(place, index)
        tags.add(CosmosPicture.Tag(index, place.x, place.y + place.radius + 1, place.radius * 2, isCentered = true, hasPlate = true))
    }
}

/** Every place joined to the nearest bigger one. */
internal fun roads(places: List<Circle>): List<Pair<Int, Int>> = (1 until places.size).map { from ->
    from to (0 until from).minBy { hypot(places[from].x - places[it].x, places[from].y - places[it].y) }
}

/** The colour of the country around a city. */
internal fun CosmosPainter.climateAroundCity(node: Int): Int {
    val country = parent(node)
    val planet = parent(parent(country))
    return world(planet).climate(seed(country) % 5, seed(node) % 5)
}

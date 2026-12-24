package dev.macontrol.cosmos

import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

// Universe, galaxy and star system. See CosmosSpace.swift.

private val SUNS = intArrayOf(0xffd27a, 0xfff1c9, 0xffa562, 0x9fd0ff, 0xff7d5c, 0xd9e8ff)
private val GALAXIES = intArrayOf(0x5aa9ff, 0xffb060, 0x5fdbe2, 0xff7d9e, 0xffdc5a, 0xc198ff, 0x96e486, 0xb9c2d0)
/** Orbits are circles seen from the side: this much flatter than wide. */
private const val TILT = 0.5
/** A sun's radius as a share of the picture's height. */
private const val SUN_SIZE = 0.075
private val CROSS = listOf(1.0 to 0.0, -1.0 to 0.0, 0.0 to 1.0, 0.0 to -1.0)

private fun sun(seed: Int) = SUNS[seed % 6]
private val CosmosPainter.galaxyRadius get() = min(width * 0.5, height * 0.95)

/** The scan root's folders have a colour each; further in, a thing's name picks it. */
private fun CosmosPainter.color(thing: CosmosThing): Int =
    if (thing.node < 0 || depth(thing.node) != 1) sun(thing.seed) else GALAXIES[index(thing.node, parent(thing.node)) % 8]

/** Dark sky with two faint clouds and stars. */
internal fun CosmosPainter.drawSpace(seed: Int, first: Int, second: Int) {
    for (y in 0 until height) for (x in 0 until width) {
        val near = clouds(x.toDouble() / 34, y.toDouble() / 26, seed)
        val far = clouds(x.toDouble() / 22 + 9, y.toDouble() / 30, seed + 5)
        var color = mix(0x05060d, first, clamp((near - 0.42) * 1.5, 0.0, 0.5))
        color = mix(color, second, clamp((far - 0.52) * 1.5, 0.0, 0.34))
        if (random(x, y, seed) < 0.011) color = mix(color, 0xffffff, 0.1 + random(y, x).pow(3) * 0.75)
        colors[y * width + x] = color
    }
}

private fun CosmosPainter.drawStar(x: Double, y: Double, radius: Double, color: Int, owner: Int?, hasRays: Boolean = false) {
    val white = 0xfffaf0
    for (row in span(y, radius * 2.6, height)) for (column in span(x, radius * 2.6, width)) {
        val distance = hypot(column - x, row - y) / radius
        if (distance < 0.62) tint(column, row, white, 1.0)
        else if (distance < 1) tint(column, row, mix(white, color, (distance - 0.62) / 0.38), 1.0)
        else tint(column, row, color, 0.5 * clamp(1 - (distance - 1) / 1.6, 0.0, 1.0).pow(2.4))
    }
    if (!hasRays) return
    var step = 1.0
    while (step < radius * 2.6) {
        for ((dx, dy) in CROSS) tint(x + dx * step, y + dy * step, 0xffffff, 0.75 * (1 - step / (radius * 2.6)))
        step += 1
    }
}

/** Arms wound around a bright core, seen at an angle. */
private fun CosmosPainter.drawSpiral(x: Double, y: Double, radius: Double, color: Int, seed: Int, strength: Double) {
    val turn = random(seed, 1) * 6.283
    val tilt = 0.52 + random(seed, 2) * 0.3
    val twist = 2.4 + random(seed, 3) * 1.8
    val arms = 2 + kotlin.math.floor(random(seed, 6) * 3)
    val hasRing = random(seed, 4) > 0.72
    val cosine = cos(turn)
    val sine = sin(turn)
    for (row in span(y, radius, height)) for (column in span(x, radius, width)) {
        val dx = column - x
        val dy = row - y
        val u = (dx * cosine + dy * sine) / radius
        val v = (-dx * sine + dy * cosine) / radius / tilt
        val distance = hypot(u, v)
        if (!(distance < 1)) continue
        val wave = 0.5 + 0.5 * cos(arms * (atan2(v, u) - twist * ln(distance + 0.07)))
        var light = exp(-distance * distance * 26) * 1.2 + exp(-distance * 5) * 0.4 + 0.09 * (1 - distance)
        light += wave * wave * wave * (1 - distance) * 1.05 * clamp(distance * 6, 0.0, 1.0)
        if (hasRing) light += exp(-(distance - 0.68) * (distance - 0.68) * 70) * 0.6
        light *= 0.74 + random(column, row, seed) * 0.52
        tint(column, row, mix(color, 0xfff3dc, clamp(exp(-distance * 6) * 1.5, 0.0, 1.0)), clamp(light, 0.0, 1.0) * strength)
    }
}

private fun CosmosPainter.inGalaxy(node: Int) = circles(CosmosPainter.Arrangement.GALAXY, node) { pack(things(node), frame, hole = height * 0.07) }

internal fun CosmosPainter.drawUniverse(node: Int) {
    drawSpace(seed(node), 0x1a2a52, 0x4a2440)
    val places = circles(CosmosPainter.Arrangement.UNIVERSE, node) { pack(things(node), frame) }
    things(node).forEachIndexed { index, thing ->
        val place = places[index]
        val color = color(thing)
        if (thing.isFolder) {
            drawSpiral(place.x, place.y, place.radius, color, thing.seed, 1.0)
            val scale = place.radius / galaxyRadius
            for ((star, circle) in things(thing.node).zip(inGalaxy(thing.node))) {
                val x = place.x + (circle.x - midX) * scale
                val y = place.y + (circle.y - midY) * scale
                tint(x, y, mix(sun(star.seed), 0xffffff, 0.5), 0.95)
                if (circle.radius * scale > 1.6) for ((dx, dy) in CROSS) tint(x + dx, y + dy, sun(star.seed), 0.45)
            }
            addDoor(index, place.x, place.y, midX, midY, scale)
        } else {
            drawStar(place.x, place.y, max(1.4, place.radius * 0.36), color, null, hasRays = true)
        }
        nameBelow(index, place)
    }
}

private fun CosmosPainter.nameBelow(index: Int, place: Circle) {
    claim(place, index)
    tags.add(CosmosPicture.Tag(index, place.x, place.y + place.radius + 1, place.radius * 2, isCentered = true))
}

private fun CosmosPainter.inSystem(node: Int) =
    circles(CosmosPainter.Arrangement.SYSTEM, node) { pack(things(node), frame, hole = height * (SUN_SIZE + 0.125), most = 0.25) }

/** A sun with its planets on their orbits, `scale` times as large as the star system scene. */
private fun CosmosPainter.drawOrbits(x: Double, y: Double, scale: Double, sunSeed: Int, node: Int, owner: Int?) {
    val things = things(node)
    val places = inSystem(node)
    for (place in places) {
        val dx = (place.x - midX) * scale
        val dy = (place.y - midY) * scale
        val reach = hypot(dx, dy / TILT)
        val steps = ceil(reach * 7)
        for (step in 0 until steps) {
            if (scale >= 0.5 && step % 3 == 0) continue
            val angle = step.toDouble() / steps * 6.283
            tint(x + cos(angle) * reach, y + sin(angle) * reach * TILT, 0xbfd0f2, 0.17)
        }
    }
    drawStar(x, y, max(1.0, height * SUN_SIZE * scale * (if (scale < 0.5) 1.5 else 1.0)), sun(sunSeed), owner)
    things.forEachIndexed { index, thing ->
        val px = x + (places[index].x - midX) * scale
        val py = y + (places[index].y - midY) * scale
        val radius = places[index].radius * scale
        if (radius < 1.3) {
            val size = if (radius < 0.75) 1 else 2
            for (a in 0 until size) for (b in 0 until size) dot(px + a, py + b, if (thing.isFolder) CosmosWorld.look(thing.seed).dot else 0xa7a9b0)
        } else if (thing.isFolder) {
            drawGlobe(px, py, radius, thing.node, owner ?: index)
        } else {
            drawMoon(px, py, radius, thing.seed, owner ?: index)
        }
    }
}

internal fun CosmosPainter.drawGalaxy(node: Int) {
    val seed = seed(node)
    drawSpace(seed, 0x18264a, 0x3d2a4c)
    val color = if (depth(node) == 1) GALAXIES[index(node, parent(node)) % 8] else sun(seed)
    drawSpiral(midX, midY, galaxyRadius, color, seed, 0.42)
    // The galaxy around you is not one of its things.
    backdrop.fill(true)
    val places = inGalaxy(node)
    things(node).forEachIndexed { index, thing ->
        val place = places[index]
        if (thing.isFolder) {
            val scale = place.radius * 2 / width
            drawOrbits(place.x, place.y, scale, thing.seed, thing.node, index)
            addDoor(index, place.x, place.y, midX, midY, scale)
        } else {
            drawStar(place.x, place.y, max(1.2, place.radius * 0.38), sun(thing.seed), index, hasRays = true)
        }
        nameBelow(index, place)
    }
}

internal fun CosmosPainter.drawSystem(node: Int) {
    val seed = seed(node)
    drawSpace(seed, 0x162547, 0x3a2a44)
    drawOrbits(midX, midY, 1.0, seed, node, null)
    val places = inSystem(node)
    things(node).forEachIndexed { index, thing ->
        nameBelow(index, places[index])
        if (thing.isFolder) addDoor(index, places[index].x, places[index].y, midX, midY, places[index].radius / globeRadius)
    }
}

/** A file beside planets: grey, with craters. */
private fun CosmosPainter.drawMoon(x: Double, y: Double, radius: Double, seed: Int, owner: Int) {
    for (row in span(y, radius, height)) for (column in span(x, radius, width)) {
        val nx = (column - x) / radius
        val ny = (row - y) / radius
        val square = nx * nx + ny * ny
        if (!(square <= 1)) continue
        val up = sqrt(1 - square)
        var color = mix(0x9a9ca4, 0x6b6d76, clamp((clouds(nx * 2.4 + 5, ny * 2.4, seed) - 0.4) * 3, 0.0, 1.0))
        if (clouds(nx * 5, ny * 5, seed + 3) < 0.36) color = mix(color, 0x3f4148, 0.6)
        val light = clamp(0.2 + (-nx * 0.6 - ny * 0.4 + up * 0.6) * 0.95, 0.07, 1.1)
        tint(column, row, mix(0x04050b, color, min(1.0, light)), if (square > 0.9) 0.8 else 1.0, owner)
    }
}

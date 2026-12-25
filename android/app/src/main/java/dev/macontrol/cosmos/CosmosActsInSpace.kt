package dev.macontrol.cosmos

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

// The acts for a planet, a sun, a star system and a galaxy. A port of `CosmosActsInSpace.swift` line by line.

// A planet: the fleet

private class Ship(val x: Double, val y: Double, val nose: Double, val size: Double, val arrival: Double, val leave: Double, val isBehind: Boolean)

internal fun CosmosStage.fleet(target: CosmosTarget, time: Double, picture: CosmosPicture) {
    val radius = target.radius
    val count = 28
    val blast = 3.45
    val goal = Spot(target.centerX, target.centerY)
    val size = Pixel.clamp(radius * 0.42, unit * 4.5, unit * 9)
    // Three shells around the planet; the ones above its middle are behind it.
    val ships = List(count) { index ->
        val angle = index.toDouble() / count * 2 * PI + (random(target.seed, index) - 0.5) * 0.16
        val far = (radius + size * 1.7) * (1 + (index % 3) * 0.3) + unit * 3
        val x = goal.x + cos(angle) * far * 1.25
        val y = goal.y + sin(angle) * far * 0.8
        Ship(
            x, y, atan2(goal.y - y, goal.x - x), size * (0.8 + (index % 3) * 0.16 + (if (index % 9 == 0) 0.45 else 0.0)),
            0.05 + random(target.seed, index, 2) * 0.75, 4.15 + random(target.seed, index, 3) * 0.45, sin(angle) < -0.25,
        )
    }
    fun fly(ship: Ship) {
        val backX = -cos(ship.nose)
        val backY = -sin(ship.nose)
        val long = width.toDouble()
        fun at(way: Double) = Spot(ship.x + backX * long * way, ship.y + backY * long * way)
        if (time < ship.arrival) {
            // Out of warp: a streak that gets shorter and ends in the ship.
            val way = Pixel.clamp((time - ship.arrival + 0.22) / 0.22, 0.0, 1.0)
            if (way > 0) line(at((1 - way) * 0.5), at(1 - way), 0.6, 0xcfe4ff, 0.8)
        } else if (time < ship.leave) {
            val settled = min(1.0, (time - ship.arrival) / 0.25)
            val drift = (1 - settled) * (1 - settled) * unit * 6
            glow(ship.x, ship.y, ship.size * 1.6, 0xbfdcff, 0.9 * (1 - settled))
            wedge(ship.x + backX * drift, ship.y + backY * drift, ship.nose, ship.size)
        } else {
            val way = (time - ship.leave) / 0.25
            if (way < 1) line(at(-way * way), at(-way), 0.6, 0xcfe4ff, 0.8 * (1 - way))
        }
    }
    for (ship in ships) if (ship.isBehind) fly(ship)

    val heat = smooth(1.1, blast, time)
    if (time < blast) {
        val swell = 1 + 0.1 * smooth(3.0, blast, time)
        val cell = max(2.0, radius * 0.22)
        draw(target, picture, heat * heat * unit * 0.8 * sin(time * 80), 0.0, swell, swell, isLight = true) { x, y, color ->
            // Cracks run over it and glow.
            if (picture.backdrop[y * width + x]) color
            else mix(mix(color, 0xc03014, heat * 0.45), 0xffd070, if (abs(Pixel.clouds(x / cell, y / cell, target.seed) - 0.5) < heat * 0.09) heat else 0.0)
        }
        glow(goal.x, goal.y, radius * 1.7, 0xff6a30, heat * heat * 0.6)
    } else {
        shatter(target, picture, time - blast)
        burst(goal.x, goal.y, radius, time - blast, 0xffa048, target.seed)
    }
    if (time > 1 && time < blast) for ((index, ship) in ships.withIndex()) {
        val beat = time * 2.6 + random(target.seed, index, 4)
        val way = beat % 1.0 * 1.3
        val shot = beat.toInt()
        val end = Spot(goal.x + (random(index, shot, 1) - 0.5) * radius * 1.3, goal.y + (random(index, shot, 2) - 0.5) * radius * 1.3)
        if (way < 1) {
            val tail = max(0.0, way - 0.3)
            fun at(way: Double) = Spot(ship.x + (end.x - ship.x) * way, ship.y + (end.y - ship.y) * way)
            line(at(tail), at(way), max(0.5, unit * 0.4), if (index % 4 == 0) 0xff5a48 else 0x7dffa0)
        } else {
            glow(end.x, end.y, unit * 5, 0xffc070, (1.3 - way) * 3)
        }
    }
    for (ship in ships) if (!ship.isBehind) fly(ship)
}

/** A long wedge with a split bow, a fin and three engines. */
private fun CosmosStage.wedge(x: Double, y: Double, nose: Double, size: Double) {
    val cosine = cos(nose)
    val sine = sin(nose)
    val flip = if (cosine < 0) -1.0 else 1.0
    fun at(along: Double, side: Double) = Spot(x + (along * cosine - side * flip * sine) * size, y + (along * sine + side * flip * cosine) * size)
    for (engine in doubleArrayOf(-0.28, 0.0, 0.28)) at(-0.78, engine).let { glow(it.x, it.y, size * 0.45, 0x6fb8ff, 1.0) }
    polygon(listOf(at(1.15, -0.05), at(-0.75, -0.52), at(-0.62, 0.0), at(0.95, 0.0)), 0xd3d9e2)
    polygon(listOf(at(1.15, 0.05), at(0.95, 0.0), at(-0.62, 0.0), at(-0.75, 0.52)), 0x7a8494)
    if (size <= 3) return
    polygon(listOf(at(0.1, 0.0), at(-0.5, -0.16), at(-0.55, 0.14)), 0x4e5766)
    polygon(listOf(at(-0.32, -0.08), at(-0.55, -0.42), at(-0.62, -0.08)), 0xaab3c1)
    line(at(0.8, 0.0), at(-0.55, 0.0), 0.4, 0x39414e, 0.8)
}

/** The thing breaks into pieces that fly apart. */
private fun CosmosStage.shatter(target: CosmosTarget, picture: CosmosPicture, time: Double) {
    val share = time / 1.4
    val cell = max(2.0, target.radius * 0.3)
    if (share >= 1) return
    for (y in target.y) for (x in target.x) {
        val index = y * width + x
        if (picture.owners[index].toInt() != target.thing || picture.backdrop[index]) continue
        val column = (x / cell + Pixel.noise(y / cell, 3.0, target.seed)).toInt()
        val row = (y / cell + Pixel.noise(x / cell, 7.0, target.seed)).toInt()
        val grown = (1.5 + random(column, row, target.seed) * 2.4) * (1 - (1 - share).pow(2))
        val toX = Math.round(x + ((column + 0.5) * cell - target.centerX) * grown).toInt()
        val toY = Math.round(y + ((row + 0.5) * cell - target.centerY) * grown).toInt()
        dot(toX, toY, mix(picture.colors[index], 0xff7a30, 0.6 * (1 - share)), 1 - smooth(0.45, 1.0, share))
    }
}

// A sun: the machine moon

internal fun CosmosStage.machineMoon(target: CosmosTarget, time: Double, picture: CosmosPicture) {
    val goal = Spot(target.centerX, target.centerY)
    val side = if (goal.x < width / 2.0) 1.0 else -1.0
    val size = unit * 19
    val blast = 3.45
    val star = Pixel.clamp(target.radius * 0.6, unit * 3, unit * 16)
    val away = (1 - smooth(0.0, 1.35, time)) + smooth(4.45, 5.15, time)
    val moon = Spot(Pixel.clamp(goal.x + side * unit * 62, size * 1.15, width - size * 1.15) + side * away * unit * 110, Pixel.clamp(goal.y - unit * 20, size * 1.2, height - size * 1.2))
    if (time < blast) {
        val heat = smooth(2.75, blast, time)
        val beat = 1 + heat * 0.35 + sin(time * 40) * heat * 0.05
        draw(target, picture, scaleX = beat, scaleY = beat, isLight = true) { x, y, color -> if (picture.backdrop[y * width + x]) color else mix(color, 0xffffff, heat * 0.5) }
        glow(goal.x, goal.y, star * (1.5 + heat * 2), 0xffe6b0, heat)
    } else {
        burst(goal.x, goal.y, star, time - blast, 0xffc04a, target.seed)
        // Rays through the dark.
        val ray = 1 - smooth(0.05, 0.9, time - blast)
        for ((dx, dy) in listOf(1 to 0, -1 to 0, 0 to 1, 0 to -1)) line(goal, Spot(goal.x + dx * star * 9, goal.y + dy * star * 9), unit * 0.9, 0xfff4d8, ray, 0.5)
    }
    if (away >= 1) return
    // The eye looks at the sun; the beams meet in front of it.
    val toSun = hypot(goal.x - moon.x, goal.y - moon.y)
    val ux = (goal.x - moon.x) / toSun
    val uy = (goal.y - moon.y) / toSun
    val eye = Spot(moon.x + ux * size * 0.5, moon.y + uy * size * 0.5 - size * 0.16)
    val focus = Spot(moon.x + ux * size * 1.3, moon.y + uy * size * 1.3)
    moonBody(moon, size, eye, smooth(1.4, 2.7, time) * (1 - smooth(blast, blast + 0.5, time)))
    val charge = smooth(1.45, 2.65, time) * (1 - smooth(blast, blast + 0.45, time))
    if (charge <= 0) return
    for (ray in 0 until 6) {
        val angle = ray * PI / 3 + 0.3
        val from = Spot(eye.x + cos(angle) * size * 0.27, eye.y + sin(angle) * size * 0.27)
        val way = min(1.0, charge * 1.6)
        line(from, Spot(from.x + (focus.x - from.x) * way, from.y + (focus.y - from.y) * way), max(0.5, unit * 0.55), 0x9ff0c0, charge)
    }
    glow(focus.x, focus.y, unit * 12 * charge, 0x8affb8, charge)
    disc(focus.x, focus.y, unit * 2.4 * charge, 0xf2fff6)
    val fire = smooth(2.65, 2.95, time)
    if (fire > 0) {
        val head = Spot(focus.x + (goal.x - focus.x) * fire, focus.y + (goal.y - focus.y) * fire)
        val thick = unit * 2 * charge
        line(focus, head, thick * 2, 0x59e890, 0.4)
        line(focus, head, thick, 0xa8ffc8, 0.95)
        line(focus, head, thick * 0.4, 0xffffff)
    }
}

/** A ball of steel plates. One side is still scaffolding, and the eye is a six-sided iris. */
private fun CosmosStage.moonBody(moon: Spot, size: Double, eye: Spot, charge: Double) {
    for (row in span(moon.y - size, moon.y + size, height)) for (column in span(moon.x - size, moon.x + size, width)) {
        val x = (column + 0.5 - moon.x) / size
        val y = (row + 0.5 - moon.y) / size
        val square = x * x + y * y
        if (square >= 1) continue
        val z = sqrt(1 - square)
        val along = atan2(x, z) * 5.5
        val up = asin(y) * 7
        val plate = random(floor(along).toInt(), floor(up).toInt(), 77)
        var color = mix(0x8f97a3, 0x6a727f, plate)
        val seam = min(along - floor(along), up - floor(up))
        if (seam < 0.09) color = mix(color, 0x3b424d, 0.7)
        // The trench all around, with lit windows.
        if (abs(y - 0.08) < 0.045) color = if (random(column, row, 3) < 0.2) 0xffe2a0 else 0x2a303a
        if (plate < 0.3 && random(column, row, 5) < 0.05) color = 0xffe9b8
        // Below, on the far side, the ribs show.
        if (y > 0.42 && (if (moon.x < eye.x) -x else x) > 0.1 && seam > 0.24) color = 0x14181f
        val light = Pixel.clamp(0.25 + (-x * 0.35 - y * 0.55 + z * 0.65), 0.12, 1.05)
        dot(column, row, mix(0x05070c, color, min(1.0, light)))
    }
    val radius = size * 0.29
    fun hexagon(radius: Double) = List(6) { Spot(eye.x + cos(it * PI / 3 + 0.3) * radius, eye.y + sin(it * PI / 3 + 0.3) * radius) }
    polygon(hexagon(radius * 1.12), 0x3b424d)
    polygon(hexagon(radius), 0x59616e)
    polygon(hexagon(radius * 0.62), 0x2b313b)
    polygon(hexagon(radius * 0.25), mix(0x11151b, 0xb8ffd4, charge))
    for (blade in hexagon(radius * 0.98)) line(blade, eye, 0.4, 0x2b313b)
    glow(eye.x, eye.y, radius * 1.5, 0x8affb8, charge * 0.7)
}

// A star system: the visitor

/**
 * Something very old that looks after galaxies its own way: a tall body with a long coiled tail, wings like blades and
 * arms that can hold a sun. Only its outline shows, in front of the light.
 */
internal fun CosmosStage.visitor(target: CosmosTarget, time: Double, picture: CosmosPicture) {
    val goal = Spot(target.centerX, target.centerY)
    val arrive = smooth(0.5, 1.7, time)
    val leave = smooth(4.5, 5.5, time)
    val taken = smooth(2.6, 4.05, time)
    shade(0x03040a, 0.55 * smooth(0.0, 0.7, time) * (1 - smooth(4.7, 5.6, time)))
    // The light behind it, with slow rays.
    val light = smooth(0.1, 1.2, time) * (1 - smooth(4.05, 4.5, time))
    val far = unit * 58
    glow(goal.x, goal.y, far, 0xffc878, 0.95 * light)
    glow(goal.x, goal.y, far * 0.5, 0xfff0cc, 0.9 * light)
    for (ray in 0 until 14) {
        val angle = ray / 14.0 * 2 * PI + time * 0.12
        val reach = far * (0.75 + 0.35 * sin(time * 1.3 + ray * 2))
        polygon(listOf(goal, Spot(goal.x + cos(angle - 0.05) * reach, goal.y + sin(angle - 0.05) * reach), Spot(goal.x + cos(angle + 0.05) * reach, goal.y + sin(angle + 0.05) * reach)), 0xffdca0, 0.13 * light)
    }
    if (arrive > 0 && leave < 1) {
        // Its rim catches the light first, then comes the dark shape.
        val shape = visitorShape(goal, smooth(0.9, 2.1, time), smooth(1.7, 2.6, time) * (1 - leave * 0.6), time, unit * 0.72 * (1 - leave * 0.65), (1 - arrive) * unit * 26 - leave * unit * 34)
        val share = arrive * (1 - leave)
        for (part in shape) draw(part, max(1.0, unit * 0.55), mix(0x2a2030, 0xffca80, light), share * 0.9)
        for (part in shape) draw(part, 0.0, 0x07060d, share)
        for ((index, orbit) in doubleArrayOf(0.0, 2.1, 4.2).withIndex()) {
            val angle = orbit + time * 1.1
            val x = goal.x + cos(angle) * unit * 33
            val y = goal.y - unit * 6 + sin(angle) * unit * 9
            disc(x, y, unit * (2 + index * 0.4), 0x07060d, share)
            disc(x - unit * 0.5, y - unit * 0.6, unit * 0.7, 0xffdca0, share * light)
        }
    }
    // The system turns, shrinks and ends between its hands.
    if (taken < 1) {
        val scale = 1 - taken * 0.97
        // Only its worlds, or its sky would lie over the figure.
        draw(target, picture, scaleX = scale, scaleY = scale, turn = taken * taken * 9, isLight = true) { x, y, color -> if (time > 0.5 && picture.backdrop[y * width + x]) CosmosStage.NONE else color }
        if (taken > 0) for (thread in 0 until 18) {
            val age = (time * 1.4 + random(target.seed, thread)) % 1.0
            val angle = random(target.seed, thread, 1) * 2 * PI + age * 4
            val reach = target.radius * 1.2 * (1 - age)
            disc(goal.x + cos(angle) * reach, goal.y + sin(angle) * reach, unit * 0.5, 0xffe8b8, age * (1 - taken * 0.5))
        }
    }
    val snap = smooth(3.85, 4.05, time) * (1 - smooth(4.05, 4.7, time))
    glow(goal.x, goal.y, unit * 16, 0xffffff, snap * 1.3)
    disc(goal.x, goal.y, unit * 1.6 * snap, 0xffffff)
}

/** A limb with two points, or a blade with more. */
private class Part(val points: List<Spot>, val from: Double = 0.0, val to: Double = 0.0)

private fun CosmosStage.draw(part: Part, rim: Double, color: Int, share: Double) {
    val points = part.points
    if (points.size == 2) return line(points[0], points[1], part.from + rim, color, share, part.to + rim)
    polygon(points, color, share)
    if (rim > 0) for (index in points.indices) line(points[index], points[(index + 1) % points.size], rim, color, share)
}

private fun visitorShape(goal: Spot, open: Double, reach: Double, time: Double, size: Double, lift: Double): List<Part> {
    val parts = ArrayList<Part>()
    val breath = sin(time * 2) * 0.6
    /** From its heart, in hundredths of the picture's height. */
    fun at(x: Double, y: Double) = Spot(goal.x + x * size, goal.y + (y + breath) * size + lift)
    fun limb(a: Spot, b: Spot, from: Double, to: Double) { parts.add(Part(listOf(a, b), from * size, to * size)) }
    val sides = doubleArrayOf(-1.0, 1.0)
    // Wings: four blades on each side that unfold like a fan.
    for (side in sides) for (blade in 0 until 4) {
        val angle = -1.35 + blade * 0.52 * open + sin(time * 1.6 + blade) * 0.03
        val long = (46 - blade * 6) * (0.35 + 0.65 * open)
        val rootX = side * 3
        val rootY = -13 + blade * 2.5
        fun tip(turn: Double, share: Double) = at(rootX + side * cos(angle + turn) * long * share, rootY + sin(angle + turn) * long * share)
        parts.add(Part(listOf(at(rootX, rootY), tip(-0.11, 0.55), tip(0.02, 1.0), tip(0.11, 0.6))))
    }
    // The tail: a chain that curls under the body.
    var last = at(0.0, 8.0)
    for (step in 1..16) {
        val way = step / 16.0
        val curl = way * way * 5.2 + sin(time * 1.4) * 0.12
        val next = at(sin(curl) * (4 + way * 13), 8 + way * 30 - (1 - cos(curl)) * 5)
        limb(last, next, 4.2 - way * 3.4, 4.2 - (way + 1.0 / 16) * 3.4)
        last = next
    }
    // Body, neck and a narrow head with a crest that sweeps back.
    limb(at(0.0, -15.0), at(0.0, 9.0), 5.2, 3.8)
    limb(at(0.0, -14.0), at(0.0, -27.0), 2.3, 1.5)
    parts.add(Part(listOf(at(0.0, -24.0), at(-3.4, -30.0), at(-2.2, -35.0), at(0.0, -37.5), at(2.2, -35.0), at(3.4, -30.0))))
    for (side in sides) {
        parts.add(Part(listOf(at(side * 1.5, -34.0), at(side * 9, -45.0), at(side * 3.6, -31.0))))
        limb(at(side * 1.5, -25.0), at(side * 5, -19.0), 0.7, 0.3)
        // Two pairs of thin arms: the upper ones hold the light, the lower ones wait.
        val handX = side * (24 - 15 * reach)
        val handY = 8 - 6 * reach
        limb(at(side * 4, -12.0), at(side * 19, -5.0), 1.5, 1.0)
        limb(at(side * 19, -5.0), at(handX, handY), 1.0, 0.7)
        for (finger in 0 until 4) limb(at(handX, handY), at(handX - side * (4 + finger % 2), handY - 4 + finger * 2.6), 0.55, 0.3)
        limb(at(side * 4, -4.0), at(side * 13, 6.0), 1.1, 0.8)
        limb(at(side * 13, 6.0), at(side * 9, 15.0), 0.8, 0.4)
    }
    return parts
}

// A galaxy: the cat

private class Coat(seed: Int) {
    private val kind = (Pixel.random(seed, 1) * 6).toInt()
    val hasSock = Pixel.random(seed, 2) < 0.5
    /** Orange, tuxedo, tabby, mackerel, grey and white. */
    val fur = intArrayOf(0xe8903a, 0x1f1f26, 0x9b9aa0, 0x8a6a48, 0x6f7885, 0xf1ece4)[kind]
    val stripe = arrayOf(0xb8601c, null, 0x55555e, 0x3c2a1c, null, null)[kind]
    val isMackerel = kind == 3
    val isWhite = kind == 5
    val paw = if (hasSock) 0xf7f3ec else fur
    val pads = if (kind == 1 && !hasSock) 0x4a3a40 else 0xf0a0a4
}

internal fun CosmosStage.cat(target: CosmosTarget, time: Double, picture: CosmosPicture) {
    val goal = Spot(target.centerX, target.centerY)
    // Where the paw comes from, and where it pushes the galaxy: two places on the edge, never the same way twice.
    val turn = random(target.seed, 3) * 2 * PI
    val bend = (random(target.seed, 4) - 0.5) * 1.5
    val most = hypot(width.toDouble(), height.toDouble()) * 2
    fun edge(angle: Double, more: Double): Spot {
        val dx = cos(angle)
        val dy = sin(angle)
        val x = if (dx > 0) (width - goal.x) / dx else if (dx < 0) -goal.x / dx else Double.POSITIVE_INFINITY
        val y = if (dy > 0) (height - goal.y) / dy else if (dy < 0) -goal.y / dy else Double.POSITIVE_INFINITY
        val reach = min(min(x, y), most) + more
        return Spot(goal.x + dx * reach, goal.y + dy * reach)
    }
    val from = edge(turn + PI, unit * 25)
    val to = edge(turn + bend, target.radius * 1.6 + unit * 14)
    val far = max(1.0, hypot(to.x - goal.x, to.y - goal.y))
    val ux = (to.x - goal.x) / far
    val uy = (to.y - goal.y) / far
    // It reaches in, taps twice to see what that is, then pushes.
    val taps = if (time > 0.6 && time < 1.2) abs(sin((time - 0.6) / 0.6 * 2 * PI)) else 0.0
    val push = Pixel.clamp((time - 1.2) / 0.75, 0.0, 1.0).pow(2)
    val back = smooth(1.98, 2.5, time)
    val gone = far * push + (if (time > 0.75) unit * 2 * (1 - taps) else 0.0)
    if (push < 1) draw(target, picture, ux * gone, uy * gone, turn = push * 2.5 + (if (time > 0.75) 0.06 * sin(time * 9) else 0.0), isLight = true)
    val size = Pixel.clamp(target.radius * 0.5, unit * 7, unit * 13)
    val hold = target.radius * 0.55 + size * 0.4 + taps * unit * 7
    val touch = Spot(goal.x + ux * gone - ux * hold, goal.y + uy * gone - uy * hold)
    val inside = smooth(0.0, 0.6, time) * (1 - back)
    paw(from, Spot(from.x + (touch.x - from.x) * inside, from.y + (touch.y - from.y) * inside), size, Coat(target.seed))
}

private fun CosmosStage.paw(from: Spot, end: Spot, size: Double, coat: Coat) {
    val long = hypot(end.x - from.x, end.y - from.y)
    if (long <= 1) return
    val ux = (end.x - from.x) / long
    val uy = (end.y - from.y) / long
    val thick = size * 0.78
    val dark = mix(coat.fur, 0, 0.45)
    /** The arm bends a little, as arms do. */
    fun at(way: Double, side: Double = 0.0): Spot {
        val out = side + sin(way * PI) * size * 0.7
        return Spot(from.x + ux * long * way - uy * out, from.y + uy * long * way + ux * out)
    }
    val pieces = max(6, (long / max(1.0, size * 0.35)).toInt())
    fun arm(extra: Double, color: (Double) -> Int) {
        for (piece in 0 until pieces) {
            val a = piece.toDouble() / pieces
            val b = (piece + 1.0) / pieces
            line(at(a), at(b), thick * (1.25 - a * 0.25) + extra, color(a), 1.0, thick * (1.25 - b * 0.25) + extra)
        }
    }
    val toes = List(4) { toe ->
        val angle = (toe - 1.5) * 0.52
        Spot(end.x + (ux * cos(angle) - uy * sin(angle)) * size * 0.95, end.y + (uy * cos(angle) + ux * sin(angle)) * size * 0.95)
    }
    val rim = max(1.0, size * 0.09)
    val sock = if (coat.hasSock) max(0.0, 1 - size * 2.1 / long) else 2.0
    arm(rim) { dark }
    disc(end.x, end.y, size + rim, dark)
    for (toe in toes) disc(toe.x, toe.y, size * 0.4 + rim, dark)
    arm(0.0) { if (it > sock) 0xf7f3ec else coat.fur }
    if (coat.stripe != null) {
        // Rings around the arm, closer together and thinner on a mackerel.
        val gap = size * (if (coat.isMackerel) 0.62 else 0.95)
        val last = min(long - size * 1.1, sock * long)
        for (ring in 0 until (max(0.0, last) / gap).toInt()) {
            val way = ring * gap / long
            val half = thick * (1.25 - way * 0.25)
            line(at(way, -half), at(min(1.0, way + size * 0.22 / long), half * (if (ring % 2 == 0) 0.35 else 0.75)), size * (if (coat.isMackerel) 0.09 else 0.16), coat.stripe)
        }
    }
    disc(end.x, end.y, size, coat.paw)
    for (toe in toes) {
        disc(toe.x, toe.y, size * 0.4, coat.paw)
        disc(toe.x + ux * size * 0.08, toe.y + uy * size * 0.08, size * 0.19, coat.pads)
    }
    // The big pad is three balls.
    fun pad(along: Double, side: Double, radius: Double) = disc(end.x + (ux * along - uy * side) * size, end.y + (uy * along + ux * side) * size, radius * size, coat.pads)
    pad(0.02, 0.0, 0.33)
    pad(-0.2, 0.26, 0.24)
    pad(-0.2, -0.26, 0.24)
    if (coat.isWhite || coat.hasSock) disc(end.x - ux * size * 0.6 - uy * size * 0.5, end.y - uy * size * 0.6 + ux * size * 0.5, size * 0.2, 0xffffff, 0.6)
}

package dev.macontrol.cosmos

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

// The acts for a box, a room, a building and everything from a neighbourhood to a continent. A port of
// `CosmosActsOnEarth.swift` line by line.

// A box: the hydraulic press

internal fun CosmosStage.press(target: CosmosTarget, time: Double, picture: CosmosPicture) {
    val top = target.y.first.toDouble()
    val floor = target.y.last + 1.0
    val left = target.x.first.toDouble()
    val right = target.x.last + 1.0
    val thin = max(1.0, unit * 0.8)
    val pressed = smooth(0.45, 1.05, time)
    // Down to the box, a breath, then through it, then up again.
    var plate = -unit * 14 + (top + unit * 14) * min(1.0, time / 0.38).pow(2)
    plate += (floor - thin - top) * pressed
    val shake = if (pressed > 0 && pressed < 1) (random((time * 40).toInt(), target.seed) - 0.5) * unit else 0.0
    val up = smooth(1.2, 1.65, time)
    if (time <= 1.05) {
        val rest = max(thin, floor - max(top, plate))
        val squash = rest / target.height
        draw(target, picture, shake, (floor - rest / 2) - target.centerY, 1 + (1 - squash) * 0.14, squash)
    } else {
        rect(left - unit * 2, floor - thin, right + unit * 2, floor, 0x3a3128, 1 - up)
    }
    val y = plate - up * (plate + unit * 16)
    val over = unit * 2.5
    val thick = unit * 6
    val middle = target.centerX
    val rod = min(target.width * 0.2, unit * 5)
    // Two cylinders in each other, shining on the left.
    fun cylinder(half: Double, low: Double, color: Int) {
        rect(middle - half, 0.0, middle + half, low, color)
        rect(middle - half * 0.6, 0.0, middle - half * 0.25, low, mix(color, 0xffffff, 0.45))
        rect(middle + half * 0.6, 0.0, middle + half, low, mix(color, 0, 0.35))
    }
    cylinder(rod * 1.5, y - thick - unit * 14, 0x59616f)
    cylinder(rod, y - thick, 0xaeb7c4)
    rect(left - over, y - thick, right + over, y, 0x454c58)
    rect(left - over, y - thick, right + over, y - thick + max(1.0, unit), 0x7d8696)
    // Yellow and black, so everyone knows.
    val stripe = max(2.0, unit * 3)
    for (row in span(y - max(1.0, unit * 2.2), y, height)) for (column in span(left - over, right + over, width)) dot(column, row, if ((column + row) / stripe % 2.0 < 1) 0xf2c230 else 0x1d1d20)
    dust(middle, floor, target.width * 0.6 + unit * 4, (time - 0.9) / 0.75, 0xb9a688, target.seed, 12)
    debris(middle, floor - unit * 2, unit * 38, time - 0.95, intArrayOf(picture.colors[target.y.first * width + target.x.first], 0xd9b45a, 0x8a6a48), target.seed, floor = floor)
}

// A room: the movers

internal fun CosmosStage.movers(target: CosmosTarget, time: Double, picture: CosmosPicture) {
    val left = target.x.first.toDouble()
    val right = target.x.last + 1.0
    val top = target.y.first.toDouble()
    val floor = target.y.last + 1.0
    val falling = smooth(3.15, 3.95, time)
    val wall = mix(picture.colors[min(target.y.first + 1, target.y.last) * width + min(target.x.first + 1, target.x.last)], 0x6e6457, 0.3)
    val doorSide = if (target.centerX < width / 2.0) 1.0 else -1.0
    val door = if (doorSide > 0) left else right
    val tall = min(min(max(target.height * 0.62, 3.0), unit * 17), target.height * 0.95)

    // What stands in the room, cut into pieces: each mover comes twice and takes one along.
    val crew = Pixel.clamp(Math.round(target.width / max(tall * 0.8, 1.0)).toDouble(), 3.0, 7.0).toInt()
    val pieces = crew * 2
    fun arrival(piece: Int) = 0.35 + (piece / crew) * 1.3 + (piece % crew) * 0.1
    // Seconds from the door to the piece, and the same back.
    val walk = 0.55
    fun slot(piece: Int) = (piece * 11 + 2) % pieces
    fun place(piece: Int) = door + doorSide * target.width * (slot(piece) + 0.5) / pieces
    val taken = BooleanArray(pieces)
    for (piece in 0 until pieces) taken[slot(piece)] = time > arrival(piece) + walk

    if (falling <= 0) {
        draw(target, picture) { x, y, color ->
            val along = if (doorSide > 0) x + 0.5 - left else right - x - 0.5
            if (!taken[min(pieces - 1, (along / target.width * pieces).toInt())]) color
            else if (y >= floor - max(1.0, unit)) mix(wall, 0x2a1d14, 0.55)
            else mix(wall, 0, (y - target.y.first) / target.height * 0.18)
        }
    }
    // The door opens to a bright hallway.
    val open = smooth(0.0, 0.25, time) * (1 - smooth(2.95, 3.15, time))
    val wide = max(1.0, tall * 0.42) * open
    if (open > 0) {
        val post = max(1.0, unit * 0.6)
        rect(if (doorSide > 0) left else right - wide, floor - tall * 1.12, if (doorSide > 0) left + wide else right, floor, 0xffe2a6)
        rect(if (doorSide > 0) left + wide else right - wide - post, floor - tall * 1.12, if (doorSide > 0) left + wide + post else right - wide, floor, 0x6b4a30)
    }
    for (piece in 0 until pieces) {
        val since = time - arrival(piece)
        val goal = place(piece)
        if (since <= 0 || since >= walk * 2 + 0.12) continue
        val isBack = since > walk + 0.12
        val way = if (isBack) 1 - (since - walk - 0.12) / walk else min(1.0, since / walk)
        val x = door + (goal - door) * way
        if (isBack) load(target, picture, goal, target.width / pieces, x, floor - tall * 1.02, tall * 0.5)
        mover(x, floor, tall, since * 15 + piece, isBack, way < 1, intArrayOf(0x2f6fb5, 0xd0702a, 0x3b8a5a)[piece % 3], target.seed + piece)
    }
    if (falling <= 0) return

    // The walls fall in: bricks drop from the edge towards the middle, and the dark behind them stays.
    val brick = max(2.0, unit * 3)
    val gap = if (brick > 3) 1 else 0
    for (row in 0 until ceil(target.height / brick).toInt()) for (column in 0 until ceil(target.width / brick).toInt()) {
        val x = left + column * brick
        val y = top + row * brick
        val edge = min(min(x - left, right - x - brick), y - top) / max(target.radius, 1.0)
        val late = Pixel.clamp(edge, 0.0, 1.0) * 0.35 + random(column, row, target.seed) * 0.15
        val way = Pixel.clamp((falling - late) / 0.5, 0.0, 1.0)
        if (way >= 1) continue
        val inX = x + (target.centerX - x) * way * 0.6
        val inY = min(floor - brick, y + (floor - y) * way * way)
        rect(max(left, inX), inY, min(right, inX + brick - gap), min(floor, inY + brick - gap), mix(wall, if (row % 2 == column % 2) 0x3b2f26 else 0xd0c2ae, 0.22), 1 - way * 0.4)
    }
    dust(target.centerX, floor, target.width * 0.45, falling, 0xa89c8a, target.seed, 18)
}

/** A piece of the room on someone's shoulders. */
private fun CosmosStage.load(target: CosmosTarget, picture: CosmosPicture, piece: Double, share: Double, x: Double, y: Double, size: Double) {
    val high = min(size * 1.1, target.height * 0.4)
    val wide = min(size * 1.5, max(share, size))
    val floor = target.y.last - max(1.0, unit)
    for (row in span(y - high, y, height)) for (column in span(x - wide / 2, x + wide / 2, width)) {
        val fromX = (piece + (column + 0.5 - x) * share / wide).toInt()
        val fromY = (floor - (y - row - 0.5) * 1.3).toInt()
        if (fromX in target.x && fromY in target.y) dot(column, row, picture.colors[fromY * width + fromX])
    }
    rect(x - wide / 2, y - max(1.0, unit * 0.5), x + wide / 2, y, 0x7a5232)
}

private fun CosmosStage.mover(x: Double, floor: Double, tall: Double, step: Double, carries: Boolean, isWalking: Boolean, suit: Int, seed: Int) {
    val head = tall * 0.13
    val hip = floor - tall * 0.42
    val neck = floor - tall * 0.74 - (if (isWalking) abs(sin(step)) * tall * 0.04 else 0.0)
    val thick = tall * 0.075
    val swing = if (isWalking) sin(step) * tall * 0.2 else tall * 0.06
    line(Spot(x, hip), Spot(x + swing, floor - thick), thick, 0x26354a)
    line(Spot(x, hip), Spot(x - swing, floor - thick), thick, 0x1d2a3c)
    line(Spot(x, hip), Spot(x, neck), thick * 1.7, suit)
    for (side in doubleArrayOf(-1.0, 1.0)) {
        val hand = if (carries) Spot(x + side * tall * 0.2, neck - tall * 0.26) else Spot(x + side * tall * 0.14 - swing * side * 0.5, hip)
        line(Spot(x + side * thick, neck + thick), hand, thick * 0.8, mix(suit, 0xffffff, 0.15))
    }
    disc(x, neck - head * 1.1, head, intArrayOf(0xf0c8a0, 0xc68e62, 0x8a5a3c)[abs(seed) % 3])
    rect(x - head, neck - head * 2.3, x + head, neck - head * 1.4, mix(suit, 0, 0.2))
}

// A building: the wreckers and the vacuum cleaner

private val HITS = doubleArrayOf(1.35, 2.15, 2.95)

internal fun CosmosStage.wreckers(target: CosmosTarget, time: Double, picture: CosmosPicture) {
    val ground = target.y.last + 1.0
    val left = target.x.first.toDouble()
    val right = target.x.last + 1.0
    val top = target.y.first.toDouble()
    // The crane stands where there is more room.
    val side = if (target.centerX < width / 2.0) 1.0 else -1.0
    val wall = if (side > 0) right else left
    val far = if (side > 0) left else right
    val falling = Pixel.clamp((time - 3.15) / 0.75, 0.0, 1.0)
    val sunk = falling * falling
    val heap = min(target.height * 0.22, unit * 15)
    val cleaning = smooth(4.55, 5.45, time)
    val colors = intArrayOf(picture.colors[target.centerY.toInt() * width + target.centerX.toInt()], 0x8c8478, 0x5c564e, 0xb4a894)

    if (falling < 1) {
        val bites = HITS.indices.map { Spot(wall - side * target.width * (0.1 + 0.16 * it), top + target.height * (0.2 + 0.24 * it)) }
        val biteRadius = min(target.width * 0.36, unit * 13) + unit * 2
        val hit = HITS.lastOrNull { it <= time }
        val shake = if (hit == null) 0.0 else max(0.0, 1 - (time - hit) / 0.3) * sin(time * 70) * unit * 1.1
        val lean = if (falling > 0) (random((time * 30).toInt(), target.seed) - 0.5) * unit * 1.6 else 0.0
        val cut = smooth(1.4, 3.1, time)
        fun paint(x: Int, y: Int, color: Int): Int {
            if (y + sunk * target.height >= ground) return CosmosStage.NONE
            for (index in bites.indices) {
                if (time < HITS[index]) continue
                val away = hypot(x - bites[index].x, y - bites[index].y) / biteRadius + (random(x / 2, y / 2, target.seed) - 0.5) * 0.35
                if (away < 0.8) return CosmosStage.NONE
                if (away < 1) return mix(color, 0x1a1512, 0.65)
            }
            // The columns at the foot, being cut.
            return if (time > 1.4 && y > ground - unit * 5 && (x - left) / target.width < cut && (x / max(2.0, unit * 2)).toInt() % 3 != 0) 0x17120f else color
        }
        draw(target, picture, shake + lean, sunk * target.height) { x, y, color -> paint(x, y, color) }
        for ((index, bite) in bites.withIndex()) {
            debris(bite.x, bite.y, unit * 34, time - HITS[index], colors, target.seed + index, 18, floor = ground)
            dust(bite.x, bite.y, biteRadius, (time - HITS[index]) / 0.8, 0xb0a594, target.seed + index, 9)
        }
    }
    // What is left lies there until it is vacuumed.
    if (falling > 0 && cleaning < 1) {
        val high = heap * smooth(0.3, 1.0, falling) * (1 - cleaning)
        val half = target.width * 0.62 * (1 - cleaning * 0.7)
        for (column in span(target.centerX - half, target.centerX + half, width)) {
            val away = (column + 0.5 - target.centerX) / half
            val up = high * (1 - away * away) * (0.75 + random(column / 2, target.seed) * 0.4)
            for (row in span(ground - up, ground, height)) dot(column, row, mix(colors[(random(column / 2, row / 2, target.seed) * 4).toInt()], 0x15110e, 0.25 + random(column, row) * 0.2))
        }
    }
    if (falling > 0) {
        dust(target.centerX, ground, target.width * 0.75 + unit * 6, (time - 3.2) / 1.5, 0xa99f90, target.seed, 40)
        dust(target.centerX, ground - target.height * 0.25, target.width * 0.5 + unit * 4, (time - 3.3) / 1.2, 0xc2b8a8, target.seed + 9, 24)
    }

    // In from the side, out again when it is done.
    val away = (1 - smooth(0.0, 0.85, time)) + smooth(3.7, 4.5, time)
    val outside = if (side > 0) width - wall + unit * 30 else wall + unit * 30
    if (away < 1) {
        val tip = Spot(wall + side * (unit * 11) + side * away * outside, min(top - unit * 8, ground - unit * 34))
        wreckingCrane(wall + side * (unit * 24 + away * outside), ground, side, tip, wall + side * away * outside, target.height, time)
        val digger = far - side * (unit * 9 + away * (if (side > 0) far + unit * 24 else width - far + unit * 24)) + side * smooth(1.4, 3.1, time) * target.width * 0.35
        cutter(digger, ground, side, time > 1.4 && time < 3.1, time, target.seed)
    }
    if (time > 4.05) vacuum(target.centerX, ground, target.width * 0.55 + unit * 5, time - 4.05, colors, target.seed)
}

private fun CosmosStage.tracks(x: Double, ground: Double, half: Double) {
    val radius = unit * 1.8
    line(Spot(x - half, ground - radius), Spot(x + half, ground - radius), radius, 0x22252b)
    for (wheel in 0 until 4) disc(x - half + half * 2 * wheel / 3, ground - radius, radius * 0.55, 0x5a606b)
}

private fun CosmosStage.wreckingCrane(x: Double, ground: Double, side: Double, tip: Spot, wall: Double, high: Double, time: Double) {
    val yellow = 0xf0b429
    val cab = ground - unit * 4
    tracks(x, ground, unit * 6)
    // The boom: two rails with struts.
    val foot = Spot(x - side * unit * 3, cab - unit * 5)
    for (shift in doubleArrayOf(-1.0, 1.0)) line(Spot(foot.x + shift * unit * 1.2, foot.y), Spot(tip.x + shift * unit * 0.5, tip.y), max(0.5, unit * 0.45), yellow)
    for (step in 0 until 9) {
        val a = step / 9.0
        val b = (step + 1) / 9.0
        val turn = if (step % 2 == 0) 1.0 else -1.0
        line(
            Spot(foot.x + (tip.x - foot.x) * a + turn * unit * 1.1 * (1 - a), foot.y + (tip.y - foot.y) * a),
            Spot(foot.x + (tip.x - foot.x) * b - turn * unit * 1.1 * (1 - b), foot.y + (tip.y - foot.y) * b), max(0.4, unit * 0.28), mix(yellow, 0, 0.25),
        )
    }
    rect(x - unit * 7, cab - unit * 7, x + unit * 7, cab, yellow)
    rect(x - unit * 7, cab - unit * 1.4, x + unit * 7, cab, 0x3a3d44)
    rect(x - side * unit * 1.5 - unit * 2.5, cab - unit * 11, x - side * unit * 1.5 + unit * 2.5, cab - unit * 5, 0x9fd8f0)
    line(Spot(x + side * unit * 6, cab - unit * 7), tip, max(0.4, unit * 0.25), 0x50555f)

    // The ball swings back after each hit and is at the wall at the next.
    val next = HITS.indexOfFirst { it > time }.let { if (it < 0) HITS.size else it }
    val last = if (next > 0) HITS[next - 1] else 0.5
    val to = if (next < HITS.size) HITS[next] else last + 1.2
    val way = Pixel.clamp((time - last) / (to - last), 0.0, 1.0)
    val out = sin(PI * way) * (if (next < HITS.size) 1.0 else max(0.0, 1 - way))
    val low = ground - high * (0.8 - 0.24 * min(next, HITS.size - 1))
    val radius = unit * 4.2
    val ball = if (next == 0 && time < 0.85) Spot(tip.x + side * unit * 4, max(tip.y + unit * 8, low))
    else Spot(wall + side * (radius * 0.4 + out * unit * 22) - side * (if (next == 0) 0.0 else min(1.0, 6 * (1 - way)) * unit * 0.5), max(tip.y + unit * 8, low - out * unit * 7))
    line(tip, ball, max(0.5, unit * 0.35), 0x2b2e35)
    disc(ball.x, ball.y, radius, 0x2c3037)
    disc(ball.x - radius * 0.3, ball.y - radius * 0.35, radius * 0.4, 0x6c7480)
}

/** An excavator with a saw instead of a bucket. */
private fun CosmosStage.cutter(x: Double, ground: Double, side: Double, isCutting: Boolean, time: Double, seed: Int) {
    val orange = 0xe2702a
    val cab = ground - unit * 4
    tracks(x, ground, unit * 4.5)
    rect(x - unit * 5, cab - unit * 4.5, x + unit * 5, cab, orange)
    rect(x - unit * 2, cab - unit * 9, x + unit * 3, cab - unit * 3.5, 0x9fd8f0)
    val elbow = Spot(x + side * unit * 9, cab - unit * 11)
    val saw = Spot(x + side * unit * 14, ground - unit * 4 + (if (isCutting) sin(time * 9) * unit else 0.0))
    line(Spot(x + side * unit * 4, cab - unit * 4), elbow, unit * 1.1, orange)
    line(elbow, saw, unit * 0.9, mix(orange, 0, 0.2))
    disc(saw.x, saw.y, unit * 3, 0xc4ccd6)
    for (tooth in 0 until 8) {
        val angle = tooth * PI / 4 + time * 25
        disc(saw.x + cos(angle) * unit * 3, saw.y + sin(angle) * unit * 3, unit * 0.6, 0x8b939e)
    }
    disc(saw.x, saw.y, unit * 0.9, 0x3a3d44)
    if (!isCutting) return
    glow(saw.x + side * unit * 3, saw.y, unit * 5, 0xffb84a, 0.8)
    for (spark in 0 until 14) {
        val beat = time * 3 + random(seed, spark)
        val age = beat % 1.0
        val angle = (random(spark, beat.toInt(), 3) - 0.3) * 1.9
        val reach = unit * 17 * age
        disc(saw.x - side * cos(angle) * reach, saw.y - sin(angle) * reach + age * age * unit * 9, unit * 0.45, if (spark % 2 == 0) 0xfff0b0 else 0xffa030, 1 - age)
    }
}

private fun CosmosStage.vacuum(middle: Double, ground: Double, wide: Double, time: Double, colors: IntArray, seed: Int) {
    val down = smooth(0.0, 0.5, time) * (1 - smooth(1.45, 1.95, time))
    val x = middle + (if (time > 0.5 && time < 1.45) sin(time * 7) * unit * 3 else 0.0)
    val mouth = -unit * 12 + (ground - unit * 7 + unit * 12) * down
    val neck = max(unit * 3.5, wide * 0.2)
    val high = unit * 9
    // Air that pulls everything up.
    if (time > 0.35 && time < 1.5) for (piece in 0 until 54) {
        val age = (time * 2.4 + random(seed, piece)) % 1.0
        val from = (random(seed, piece, 2) * 2 - 1) * wide * 1.5
        val pull = age * age
        val y = ground - (ground - mouth) * pull - random(seed, piece, 4) * unit * 3 * (1 - age)
        disc(x + from * (1 - pull) + sin(age * 9 + piece) * unit, y, unit * (0.5 + random(seed, piece, 3) * 0.8), colors[piece % colors.size], min(1.0, age * 5))
    }
    // The hose, ring by ring, up out of the picture.
    val ring = max(2.0, unit * 2.4)
    for (row in span(0.0, mouth - high, height)) {
        val up = mouth - high - row
        val bend = sin(up / (unit * 26) + time * 1.5) * min(up * 0.08, unit * 5)
        val color = if ((up / ring).toInt() % 2 == 0) 0x4d5462 else 0x79828f
        for (column in span(x + bend - neck, x + bend + neck, width)) {
            val across = (column + 0.5 - x - bend) / neck
            dot(column, row, mix(color, if (across < 0) 0xffffff else 0, abs(across + 0.35) * (if (across < 0) 0.12 else 0.4)))
        }
    }
    polygon(listOf(Spot(x - neck, mouth - high), Spot(x + neck, mouth - high), Spot(x + wide, mouth - unit * 2), Spot(x + wide, mouth), Spot(x - wide, mouth), Spot(x - wide, mouth - unit * 2)), 0xc8453b)
    polygon(listOf(Spot(x - neck * 0.7, mouth - high), Spot(x - neck * 0.2, mouth - high), Spot(x - wide * 0.45, mouth - unit * 2), Spot(x - wide * 0.8, mouth - unit * 2)), 0xe88074)
    rect(x - wide, mouth - max(1.0, unit * 1.4), x + wide, mouth, 0x23262d)
    rect(x - neck * 1.15, mouth - high - unit * 1.5, x + neck * 1.15, mouth - high + unit * 0.5, 0x23262d)
}

// A city, a country, a continent: the laser

internal fun CosmosStage.laser(target: CosmosTarget, time: Double, picture: CosmosPicture) {
    val goal = Spot(target.centerX, target.centerY)
    val base = Spot(width * (if (goal.x < width / 2.0) 0.66 else 0.34), height + unit * 12)
    val hit = 3.1
    val size = max(unit * 14, min(min(target.radius * 1.25, unit * 30), goal.y / 1.95))
    // The place glows where the beam arrives, then burns, and what is left is a crater that goes with the smoke.
    val heat = smooth(2.85, hit + 0.2, time)
    val burned = smooth(hit + 0.1, hit + 0.8, time)
    val gone = smooth(4.3, 5.4, time)
    if (gone < 1) draw(target, picture) { x, y, color ->
        val away = hypot(x - goal.x, y - goal.y) / max(target.radius, 1.0)
        val hot = Pixel.clamp(heat * 1.7 - away, 0.0, 1.0)
        val ash = mix(0x1b1512, 0x5a2414, random(x, y, target.seed) * (1 - gone))
        mix(mix(mix(color, 0xff6a30, hot * 0.75), ash, Pixel.clamp(burned * 2.2 - away, 0.0, 1.0) * 0.9), pixels[y * width + x], gone)
    }
    if (time < hit) reticle(goal, target.radius * 1.05 + unit * 3, time)

    val out = smooth(0.0, 0.7, time) * (1 - smooth(4.6, 5.3, time))
    val tip = Spot(base.x + (goal.x - base.x) * 0.46 * out, base.y + (goal.y - base.y) * 0.46 * out)
    val charge = smooth(0.7, 2.05, time)
    val fire = Pixel.clamp((time - 2.05) / 1, 0.0, 1.0)
    val dying = smooth(hit + 0.35, hit + 0.75, time)
    if (fire > 0 && dying < 1) {
        // Farther away it is thinner; the head takes a second to get there.
        val way = fire * fire * (3 - 2 * fire)
        val head = Spot(tip.x + (goal.x - tip.x) * way, tip.y + (goal.y - tip.y) * way)
        val thick = unit * 2.6 * (1 + sin(time * 60) * 0.12) * (1 - dying)
        val end = thick * (1 - 0.6 * way)
        line(tip, head, thick * 2, 0xff2a1c, 0.35, end * 2)
        line(tip, head, thick, 0xff5040, 0.9, end)
        line(tip, head, thick * 0.45, 0xfff0ea, 1.0, end * 0.45)
        glow(head.x, head.y, unit * 9, 0xff5a40, 0.9)
    }
    if (out > 0) gun(base, tip, charge * (1 - dying))
    if (charge > 0 && dying < 1) {
        // Sparks gather at the tip until it is full.
        if (time < 2.2) for (spark in 0 until 34) {
            val age = (time * 1.5 + random(target.seed, spark)) % 1.0
            val angle = random(target.seed, spark, 2) * 2 * PI + age * 2
            val reach = unit * 20 * (1 - age) * (0.5 + random(spark, 5) * 0.5)
            disc(tip.x + cos(angle) * reach, tip.y + sin(angle) * reach, unit * 0.55, 0xff8a70, age * charge)
        }
        glow(tip.x, tip.y, unit * (5 + 9 * charge), 0xff3020, charge * (1 - dying))
        disc(tip.x, tip.y, unit * 3 * charge * (1 - dying) * (1 + sin(time * 45) * 0.08), 0xffd8cc)
    }
    mushroom(goal, size, time - hit, target.seed)
}

private fun CosmosStage.reticle(goal: Spot, size: Double, time: Double) {
    val radius = size * (1 + 1.6 * (1 - smooth(0.2, 1.0, time)))
    val share = smooth(0.1, 0.5, time) * 0.85
    val steps = max(24, (radius * 6).toInt())
    for (step in 0 until steps) {
        if (step * 12 / steps % 3 == 0) continue
        val angle = step.toDouble() / steps * 2 * PI + time * 0.8
        dot((goal.x + cos(angle) * radius).toInt(), (goal.y + sin(angle) * radius).toInt(), 0xff5a4a, share)
    }
    for ((dx, dy) in listOf(1 to 0, -1 to 0, 0 to 1, 0 to -1)) {
        line(Spot(goal.x + dx * radius * 0.8, goal.y + dy * radius * 0.8), Spot(goal.x + dx * radius * 1.2, goal.y + dy * radius * 1.2), 0.5, 0xff5a4a, share)
    }
}

/** The ship's gun, seen from its cockpit: wide here, narrow over there. */
private fun CosmosStage.gun(base: Spot, tip: Spot, charge: Double) {
    val far = hypot(tip.x - base.x, tip.y - base.y)
    if (far <= 1) return
    val ux = (tip.x - base.x) / far
    val uy = (tip.y - base.y) / far
    fun at(way: Double, side: Double) = Spot(base.x + ux * far * way - uy * side, base.y + uy * far * way + ux * side)
    fun barrel(from: Double, to: Double, nearSize: Double, endSize: Double, color: Int) {
        val near = nearSize * unit
        val end = endSize * unit
        polygon(listOf(at(from, -near), at(to, -end), at(to, end), at(from, near)), color)
        polygon(listOf(at(from, -near * 0.7), at(to, -end * 0.7), at(to, -end * 0.3), at(from, -near * 0.3)), mix(color, 0xffffff, 0.3))
        polygon(listOf(at(from, near * 0.6), at(to, end * 0.6), at(to, end), at(from, near)), mix(color, 0, 0.4))
        polygon(listOf(at(to - 0.03, -end * 1.15), at(to, -end * 1.15), at(to, end * 1.15), at(to - 0.03, end * 1.15)), 0x2a2f39)
    }
    barrel(0.0, 0.5, 13.0, 9.0, 0x4b5260)
    barrel(0.42, 0.8, 7.0, 5.0, 0x6a7382)
    barrel(0.74, 1.0, 4.2, 3.2, 0x8a94a4)
    // Lamps light up one after the other while it charges.
    for (lamp in 0 until 6) {
        val place = at(0.12 + lamp * 0.12, 0.0)
        disc(place.x, place.y, unit * (1.5 - lamp * 0.15), if (charge * 6 > lamp) 0xff4a38 else 0x2a1a1c)
    }
}

private fun CosmosStage.mushroom(goal: Spot, size: Double, time: Double, seed: Int) {
    if (time <= 0) return
    val fade = 1 - smooth(1.55, 2.4, time)
    val grown = 1 - (1 - min(1.0, time / 1.5)).pow(2.4)
    val cool = smooth(0.15, 1.5, time)
    // One soft flash. Nothing here flickers.
    glow(goal.x, goal.y, size * 3.4, 0xfff2d8, 1.5 * (1 - smooth(0.0, 0.7, time)))
    // The wave runs over the ground.
    for (ring in 0 until 2) {
        val reach = size * (0.3 + grown * (1.7 + ring * 0.35))
        val steps = max(30.0, reach * 7).toInt()
        for (step in 0 until steps) {
            val angle = step.toDouble() / steps * 2 * PI
            disc(goal.x + cos(angle) * reach, goal.y + sin(angle) * reach * 0.3, unit * 0.9 * (1 - grown * 0.6), 0xe8d2b4, 0.55 * (1 - smooth(0.4, 1.3, time)))
        }
    }
    val foot = goal.y + size * 0.1
    val head = goal.y - size * 1.35 * grown
    fun puff(x: Double, y: Double, radius: Double, index: Int, heat: Double) {
        val smoke = mix(0x55473f, 0x9c8a7a, random(seed, index, 1))
        val fireball = mix(0xffe08a, 0xff6a22, random(seed, index, 2))
        val color = mix(fireball, smoke, Pixel.clamp(cool * 1.5 - heat, 0.0, 1.0))
        disc(x, y, radius, mix(color, 0x1a1210, 0.3), 0.9 * fade)
        disc(x - radius * 0.18, y - radius * 0.2, radius * 0.78, color, 0.9 * fade)
    }
    for (index in 0 until 10) puff(goal.x + (index / 9.0 * 2 - 1) * size * 0.85 * grown, foot - size * 0.06, size * 0.2 * grown, index, 0.0)
    for (index in 0 until 9) {
        val way = index / 8.0
        val thin = 0.2 + 0.1 * (way * 2 - 1).pow(2)
        puff(goal.x + sin(way * 7 + time * 2) * size * 0.04, foot + (head - foot) * way, size * thin * min(1.0, grown * 1.4), index + 20, way * 0.4)
    }
    // The cap rolls: its balls go up in the middle and down at the rim.
    for (index in 0 until 24) {
        val angle = index / 24.0 * 2 * PI + time * 0.9
        val depth = sin(angle * 2 + index)
        val wide = size * 0.72 * grown
        puff(goal.x + cos(angle) * wide, head + sin(angle) * wide * 0.36 + depth * unit, size * (0.24 + random(seed, index, 8) * 0.1) * grown, index + 40, 0.15 + 0.3 * random(seed, index, 9))
    }
    for (index in 0 until 7) puff(goal.x + (index / 6.0 * 2 - 1) * size * 0.45 * grown, head - size * 0.16 * grown, size * 0.33 * grown, index + 70, 0.5)
}

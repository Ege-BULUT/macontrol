package dev.macontrol.cosmos

import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

// City and neighbourhood, and the buildings in them. See CosmosTown.swift.

/** What a file is, which picks its building and its furniture. */
enum class Kind {
    VIDEO, IMAGE, ARCHIVE, AUDIO, DATA, TEXT, CODE, OTHER;

    companion object {
        fun of(name: String) = when (name.lowercase().split('.').lastOrNull { it.isNotEmpty() } ?: "") {
            "mov", "mp4", "mkv", "avi", "m4v", "fcpbundle", "webm", "3gp" -> VIDEO
            "photoslibrary", "png", "jpg", "jpeg", "heic", "gif", "raw", "psd", "tiff", "webp", "dng" -> IMAGE
            "zip", "xip", "dmg", "iso", "gz", "tar", "tgz", "pkg", "7z", "rar", "xz", "ipsw", "apk", "apks", "xapk", "obb" -> ARCHIVE
            "mp3", "wav", "aif", "aiff", "flac", "m4a", "logicx", "band", "opus", "ogg" -> AUDIO
            "db", "sqlite", "sqlite3", "vpk", "bin", "dat", "img", "data", "pack", "safetensors", "gguf" -> DATA
            "pdf", "doc", "docx", "txt", "md", "pages", "key", "numbers", "xls", "xlsx" -> TEXT
            "app", "exe", "dylib", "so", "a", "o", "js", "node", "wasm" -> CODE
            else -> OTHER
        }
    }
}

private enum class Roof { GABLE, HIP, FLAT, MAST, TANK, STEPS, GARDEN, SPIRE, HELIPAD, SIGN, DOME, ARCH, TANKS }
private enum class Base { DOOR, SHOP, ARCADE, GLASS, MARQUEE, COLUMNS, GATE }

/** A building is a roof, a pattern of windows and a ground floor, so few pieces give many buildings. */
private class Design(val roof: Roof, val windows: Int, val base: Base, val wall: Int)

private val DESIGNS = mapOf(
    Kind.VIDEO to Design(Roof.SIGN, 4, Base.MARQUEE, 0x8c3f46),
    Kind.IMAGE to Design(Roof.GABLE, 5, Base.COLUMNS, 0xa59a86),
    Kind.ARCHIVE to Design(Roof.ARCH, 6, Base.GATE, 0x7a6a50),
    Kind.AUDIO to Design(Roof.DOME, 1, Base.ARCADE, 0x6b5a86),
    Kind.DATA to Design(Roof.TANKS, 6, Base.GATE, 0x5f7484),
    Kind.TEXT to Design(Roof.GABLE, 1, Base.COLUMNS, 0x8a7c66),
    Kind.CODE to Design(Roof.MAST, 2, Base.GLASS, 0x3b6a8c),
)
private val SMALL_ROOFS = arrayOf(Roof.GABLE, Roof.GABLE, Roof.HIP, Roof.FLAT)
private val TALL_ROOFS = arrayOf(Roof.MAST, Roof.TANK, Roof.STEPS, Roof.GARDEN, Roof.SPIRE, Roof.FLAT, Roof.HELIPAD, Roof.SIGN)
private val SMALL_BASES = arrayOf(Base.DOOR, Base.SHOP, Base.DOOR)
private val TALL_BASES = arrayOf(Base.DOOR, Base.SHOP, Base.ARCADE, Base.GLASS, Base.DOOR)
private val WALLS = intArrayOf(0x3a5f97, 0x2f7480, 0x86604a, 0x456f63, 0x50629a, 0x6d7686, 0x9a5a48, 0x7b7a56, 0x5a5a78, 0x3f7a68)
private val GLOW = intArrayOf(0xffd98a, 0xffcb6b, 0xffeebd)
private val DUSK = intArrayOf(0x0a1122, 0x0d182e, 0x12233f, 0x1b3250, 0x33455c, 0x5d4f55, 0x7d5548)
private val LEAVES = intArrayOf(0x2f6b4a, 0x3d7d4f, 0x2a5c55)
private val TILES = intArrayOf(0x9a4a3a, 0x5a4a52, 0x4a5568, 0x8a5a3a)
private val SIGNS = intArrayOf(0xff8fa8, 0x8fe0ff, 0xffd98a)
private val AWNINGS = intArrayOf(0xc2453c, 0x3c7a5c, 0x3f69a8)
/** How much wider than its circle in the city a neighbourhood is. */
private const val BLOCK_REACH = 2.12

internal fun wall(seed: Int) = WALLS[seed % 10]

// Street furniture

/** Evening sky with a skyline and the moon, down to the ground line. */
internal fun CosmosPainter.drawDusk(ground: Int, seed: Int, hasMoon: Boolean = true) {
    val high = ground.toDouble()
    for (y in 0 until ground) {
        val sky = Pixel.ramp(DUSK, (y / high).pow(1.35))
        for (x in 0 until width) {
            val isStar = y < high * 0.7 && random(x, y, seed) < 0.009
            colors[y * width + x] = if (isStar) mix(sky, 0xffffff, 0.2 + random(y, x) * 0.6) else sky
        }
    }
    var x = 0
    var index = 0
    while (x < width) {
        val across = 4 + floor(random(index, 91, seed) * 9)
        val up = whole(high * (0.08 + random(index, 17, seed).pow(2.0) * 0.36))
        val color = mix(0x14223b, Pixel.ramp(DUSK, (1 - up / high).pow(1.35)), 0.2)
        for (a in x until min(width, x + across)) for (b in max(0, ground - up) until ground) {
            val isLit = b % 4 == 0 && a > x && a < x + across - 1 && random(a, b, seed) < 0.13
            colors[b * width + a] = if (isLit) 0x5f5a4c else color
        }
        x += across + (if (random(index, 5, seed) < 0.25) 2 else 0)
        index++
    }
    if (hasMoon) {
        val radius = max(4.0, high * 0.12)
        val moonX = width - radius * 2.2
        val moonY = radius * 1.9
        for (y in span(moonY, radius, ground)) for (column in span(moonX, radius, width)) {
            val distance = hypot(column - moonX, y - moonY) / radius
            if (!(distance <= 1)) continue
            val face = mix(0xffe9b8, 0xd8bd86, clamp((clouds(column.toDouble() / 4, y.toDouble() / 4, seed) - 0.45) * 3, 0.0, 1.0))
            colors[y * width + column] = mix(colors[y * width + column], face, if (distance > 0.9) 0.6 else 1.0)
        }
    }
    for (y in ground until height) for (column in 0 until width)
        colors[y * width + column] = if (y == ground) 0x5b6a84 else if (y == ground + 1) 0x232f45 else 0x0c1424
}

internal fun CosmosPainter.drawTree(x: Int, ground: Int, seed: Int) {
    val high = 2 + floor(random(seed, x) * 3)
    val color = LEAVES[floor(random(x, seed) * 3)]
    dot(x, ground - 1, 0x5a4433)
    for (y in 0 until high) for (a in -1..1) if (y < high - 1 || a == 0) dot(x + a, ground - 2 - y, if (a == 1) mix(color, 0, 0.25) else color)
}

internal fun CosmosPainter.drawLamp(x: Int, ground: Int) {
    for (y in 1..5) dot(x, ground - y, 0x46526a)
    dot(x + 1, ground - 5, 0xffe2a0)
    tint(x + 1, ground - 4, 0xffe2a0, 0.35)
    tint(x + 2, ground - 4, 0xffe2a0, 0.18)
    tint(x, ground - 4, 0xffe2a0, 0.18)
}

private fun CosmosPainter.drawCar(x: Int, ground: Int, color: Int) {
    fill(x, ground - 2, 5, 1, color)
    fill(x + 1, ground - 3, 3, 1, mix(color, 0xbfe0ff, 0.5))
    dot(x + 1, ground - 1, 0x101318)
    dot(x + 3, ground - 1, 0x101318)
    dot(x + 5, ground - 2, 0xffe9b0)
}

// Buildings

/**
 * A building of `across` by `up` pixels standing on `ground`. `floors` are the shares its storeys have of its height,
 * from the ground up, so the bands outside match the floors inside.
 */
internal fun CosmosPainter.drawHouse(
    x: Int, across: Int, ground: Int, up: Int, seed: Int, owner: Int?, kind: Kind? = null, wall: Int? = null, floors: List<Double> = emptyList(),
) {
    val isSmall = up < 13 && across > 5
    val own = kind?.let { DESIGNS[it] }
    val design = own ?: Design(
        if (isSmall) SMALL_ROOFS[floor(random(seed, 21) * 4)] else TALL_ROOFS[floor(random(seed, 21) * 8)], floor(random(seed, 3) * 6),
        if (isSmall) SMALL_BASES[floor(random(seed, 9) * 3)] else TALL_BASES[floor(random(seed, 9) * 5)], wall(seed),
    )
    val paint = wall ?: design.wall
    val end = x + across
    val top = ground - up
    val side = if (across > 13) 2 else if (across > 5) 1 else 0
    val dark = mix(paint, 0x050a14, 0.4)
    val ink = mix(paint, 0x050a14, 0.45)
    val bright = mix(paint, 0xffffff, 0.25)
    val isGabled = design.roof == Roof.GABLE || design.roof == Roof.HIP
    var slope = 0
    if (isGabled && across > 5 && up > 6) slope = min(floor(up * 0.45), ceil(across / 2.6))
    if ((design.roof == Roof.DOME || design.roof == Roof.ARCH) && up > 7) slope = min(floor(up * 0.4), ceil(across / 3.2))

    val front = top + slope
    val high = ground - front
    /** The storey at a share of the height. */
    fun storey(share: Double): Int {
        var index = 0
        var sum = 0.0
        while (index < floors.size - 1) {
            sum += floors[index]
            if (!(sum < share)) break
            index++
        }
        return index
    }
    for (row in 0 until max(high, 0)) for (a in 0 until across) {
        var color = if (a >= across - side) dark else paint
        if (row == 0) {
            color = mix(color, 0xffffff, 0.2)
        } else if (a > 0 && a < across - side - (if (across > 4) 1 else 0) && row < high - 3) {
            val isGlass: Boolean
            val chance: Double
            when (design.windows) {
                0 -> { isGlass = a % 2 == 1 && row % 3 == 1; chance = random(seed + a, row) }
                1 -> { isGlass = a % 3 != 0 && row % 4 != 0 && row % 4 != 3; chance = random(seed + a / 3, row shr 2) }
                2 -> { isGlass = a % 2 == 1 && row % 6 != 0; chance = random(seed + a, row / 6) }
                3 -> { isGlass = a % 5 != 0 && (row % 4 == 1 || row % 4 == 2 && across > 12); chance = random(seed + a / 5, row shr 2) }
                4 -> { isGlass = a % 4 != 0 && (row % 7 == 2 || row % 7 == 3); chance = random(seed + (a shr 2), row / 7) }
                5 -> { isGlass = row % 5 == 2 && a % 3 == 1; chance = random(seed + a, row) * 0.8 }
                else -> { isGlass = row % 8 == 3 && a % 4 > 1; chance = random((seed + a) shr 2, row) * 1.2 }
            }
            if (isGlass) color = if (chance < 0.46) GLOW[floor(chance * 97) % 3] else ink
            else if (design.windows == 1 && row % 4 == 3 && across > 8 && a % 3 != 0) color = bright
        }
        if (floors.isNotEmpty()) {
            val here = storey((high - row - 0.5) / high)
            if (here % 2 == 1) color = mix(color, 0x0b1322, 0.24)
            if (high > 7 && row > 0 && storey((high - row + 0.5) / high) != here) color = mix(paint, 0xffffff, 0.34)
        }
        dot(x + a, front + row, color, owner)
    }
    for (row in 0 until slope) {
        val way = (row + 1).toDouble() / slope
        val half = if (isGabled) (if (design.roof == Roof.HIP) 0.45 + 0.55 * way else way) else sqrt(1 - (1 - way) * (1 - way))
        val reach = max(1, whole(across.toDouble() / 2 * half)).toDouble()
        val center = x + (across - 1).toDouble() / 2
        val color = if (isGabled && own == null) TILES[seed % 4] else mix(paint, 0xffffff, if (isGabled) 0.12 else 0.1)
        for (a in ceil(center - reach)..floor(center + reach)) if (a >= x && a < end)
            dot(a, top + row, if (a > center + reach * 0.45) mix(color, 0x050a14, 0.35) else if (row == 0) mix(color, 0xffffff, 0.25) else color, owner)
    }
    drawRoof(design.roof, x, across, top, up, seed, paint, side)
    drawBase(design.base, x, across, ground, up, seed, paint, side, owner)
}

private fun CosmosPainter.drawRoof(roof: Roof, x: Int, across: Int, top: Int, up: Int, seed: Int, wall: Int, side: Int) {
    val center = x + across / 2
    val end = x + across
    val dark = mix(wall, 0x050a14, 0.4)
    val ink = mix(wall, 0x050a14, 0.45)
    val bright = mix(wall, 0xffffff, 0.25)
    when (roof) {
        Roof.MAST -> if (across > 4) {
            val high = floor(min(7.0, 3 + up.toDouble() / 6))
            for (y in 1..high) dot(center, top - y, mix(wall, 0xffffff, 0.3))
            dot(center, top - high - 1, 0xff6a55)
        }
        Roof.SPIRE -> if (across > 4) for (y in 1..6) {
            val reach = floor((6 - y) / 2.4)
            for (a in -reach..reach) dot(center + a, top - y, if (a > 0) dark else bright)
        }
        Roof.TANK -> if (across > 6) {
            fill(x + 2, top - 4, 4, 3, 0x7a5a44)
            fill(x + 3, top - 5, 2, 1, 0x5a4436)
            dot(x + 2, top - 1, ink)
            dot(x + 5, top - 1, ink)
        }
        Roof.STEPS -> if (across > 7) {
            fill(x + 2, top - 2, across - 4 - side, 2, mix(wall, 0xffffff, 0.08))
            fill(x + 4, top - 4, max(1, across - 8 - side), 2, wall)
        }
        Roof.GARDEN -> for (a in 1 until across - 1 step 3) drawTree(x + a, top, seed)
        Roof.HELIPAD -> if (across > 8) {
            fill(x + 2, top - 1, across - 4, 1, 0x8d97a8)
            dot(x + 2, top - 2, 0xff6a55)
            dot(x + across - 3, top - 2, 0xff6a55)
        }
        Roof.SIGN -> if (across > 5) {
            fill(x + 1, top - 4, across - 3, 3, 0x1b1420)
            for (a in 0 until across - 3) if (random(seed, a) < 0.8) dot(x + 1 + a, top - 3, SIGNS[seed % 3])
            dot(x + 2, top - 1, ink)
            dot(x + across - 3, top - 1, ink)
        }
        Roof.TANKS -> if (across > 6) for (a in x + 1 until end - 4 step 5) {
            fill(a, top - 5, 4, 5, 0x9aa6b4)
            fill(a + 3, top - 5, 1, 5, 0x5f6b7a)
            fill(a + 1, top - 6, 2, 1, 0xb9c4d0)
        }
        Roof.DOME -> if (across > 5) {
            dot(center, top - 1, bright)
            dot(center, top - 2, bright)
        }
        else -> {}
    }
}

private fun CosmosPainter.drawBase(base: Base, x: Int, across: Int, ground: Int, up: Int, seed: Int, wall: Int, side: Int, owner: Int?) {
    val center = x + across / 2
    val ink = mix(wall, 0x050a14, 0.45)
    val bright = mix(wall, 0xffffff, 0.25)
    val y = ground - 3
    val door = 0x2a1c16
    if (up <= 7 || across <= 4) {
        if (across > 3) dot(center, ground - 1, door, owner)
        return
    }
    val front = 1 until max(1, across - side - 1)
    when (base) {
        Base.SHOP -> for (a in front) {
            dot(x + a, y - 1, if (a % 2 == 1) 0xe8e2d4 else AWNINGS[seed % 3], owner)
            dot(x + a, y, 0xffe2a0, owner)
            dot(x + a, y + 1, 0xffe2a0, owner)
        }
        Base.COLUMNS -> for (a in front) for (row in -1 until 3) dot(x + a, y + row, if (a % 3 == 1) mix(wall, 0xffffff, 0.45) else ink, owner)
        Base.GATE -> {
            for (a in 1 until across - side - 3 step 5) for (row in -1 until 3) for (b in 0 until 3) dot(x + a + b, y + row, if (row % 2 != 0) 0x3d4654 else 0x566274, owner)
            return
        }
        Base.MARQUEE -> for (a in front) {
            dot(x + a, y - 2, if (a % 2 == 1) 0xfff0c0 else 0xffb347, owner)
            dot(x + a, y - 1, 0x2a1016, owner)
            dot(x + a, y + 1, 0xffd98a, owner)
        }
        Base.ARCADE -> for (a in front) for (row in 0 until 3) dot(x + a, y + row, if (a % 4 == 0 || a % 4 != 2 && row == 0) bright else 0xffd98a, owner)
        Base.GLASS -> for (a in front) for (row in 0 until 3) dot(x + a, y + row, if (a % 4 == 0) ink else mix(0x9fd8f0, 0xffe9b0, random(seed, a) * 0.6), owner)
        Base.DOOR -> {}
    }
    dot(center, ground - 1, door, owner)
    dot(center, ground - 2, door, owner)
}

/** A thing that can't be entered: one building on its own, made for what the file is. */
internal fun CosmosPainter.drawAlone(thing: CosmosThing, x: Double, y: Double, radius: Double, owner: Int, most: Double = Double.POSITIVE_INFINITY) {
    val size = min(radius, most)
    val across = max(1, whole(size * 1.5))
    val up = max(1, whole(size * 1.35))
    drawHouse(whole(x - across.toDouble() / 2), across, whole(y + size * 0.7), up, thing.seed, owner, Kind.of(thing.name))
}

// Towns

private fun CosmosPainter.inTown(node: Int) = circles(CosmosPainter.Arrangement.TOWN, node) { pack(things(node), frame, most = 0.46) }

/** A town `scale` times as large as the city scene: paved ground, roads, and a neighbourhood for each folder. */
internal fun CosmosPainter.drawTown(x: Double, y: Double, scale: Double, node: Int, owner: Int?) {
    if (width * scale < 5) {
        dot(x, y, 0xffe6ae, owner)
        dot(x + 1, y, 0xffcf7a, owner)
        dot(x, y - 1, 0xd9b27a, owner)
        return
    }
    val things = things(node)
    val isFull = scale == 1.0
    val places = inTown(node).map { Circle(x + (it.x - midX) * scale, y + (it.y - midY) * scale, it.radius) }
    things.forEachIndexed { index, thing ->
        val place = places[index]
        val radius = place.radius * scale * 1.12
        for (row in max(0, floor(place.y - radius * 0.55)) until max(0, min(height, floor(place.y + radius * 0.95) + 1))) for (column in span(place.x, radius * 1.25, width)) {
            val across = (column - place.x) / 1.22
            val down = (row - place.y - radius * 0.2) / 0.72
            val distance = hypot(across, down) / radius + (Pixel.noise(column.toDouble() / 4, row.toDouble() / 3, thing.seed) - 0.5) * 0.35
            if (distance < 1) tint(column, row, if ((column + row * 3) % 7 == 0) 0x565c66 else 0x474c57, if (isFull) 0.86 else 0.75, owner)
        }
    }
    for ((start, end) in roads(inTown(node))) {
        val from = places[end]
        val to = places[start]
        val first = from.y + from.radius * scale * 0.62
        val last = to.y + to.radius * scale * 0.62
        for (lane in 0 until (if (isFull) 3 else 1)) {
            val isMiddle = isFull && lane == 1
            stroke(from.x, first + lane, to.x, last + lane, if (isMiddle) 0xb9ae86 else 0x30343d, if (isFull) 0.95 else 0.8, if (isMiddle) 2 else 0)
        }
    }
    for (index in things.indices.sortedWith(compareBy({ places[it].y }, { it }))) {
        val thing = things[index]
        val place = places[index]
        if (thing.isFolder) drawBlock(place.x, place.y, scale * place.radius * BLOCK_REACH / width, thing.node, owner ?: index)
        else drawAlone(thing, place.x, place.y, place.radius * scale * 0.8, owner ?: index)
    }
}

internal fun CosmosPainter.drawCity(node: Int) {
    val seed = seed(node)
    val ground = mix(climateAroundCity(node), 0x141b3a, 0.46)
    for (y in 0 until height) for (x in 0 until width) {
        val woods = clouds(x.toDouble() / 9, y.toDouble() / 6, seed)
        val leaves = clouds(x.toDouble() / 3, y / 2.4, seed + 3)
        var color = mix(ground, 0x0f1f24, clamp((0.55 - woods) * 2 + (0.5 - leaves), 0.0, 0.75))
        if (woods > 0.62 && leaves > 0.5) color = if (random(x, y) < 0.4) 0x1d4433 else 0x275640
        val river = abs(y - height * (0.8 + sin(x.toDouble() / width * 5 + (seed % 6).toDouble()) * 0.09))
        if (river < 2.2) color = mix(0x2a6a94, 0xa8d4e4, if (random(x shr 1, y, seed) < 0.08) 0.5 else 0.0)
        colors[y * width + x] = color
    }
    drawTown(midX, midY, 1.0, node, null)
    val places = inTown(node)
    things(node).forEachIndexed { index, thing ->
        val place = places[index]
        claim(place, index)
        tags.add(CosmosPicture.Tag(index, place.x, place.y + place.radius * 0.85 + 1, place.radius * 2, isCentered = true, hasPlate = true))
        if (thing.isFolder) addDoor(index, place.x, place.y, midX, midY, place.radius * BLOCK_REACH / width)
    }
}

// Streets

/** The ground line of the neighbourhood scene. The names stand below it. */
private val CosmosPainter.street get() = height - line * 4 - 2

/** A name broken after each space, dash, dot and underscore. */
internal fun words(name: String, keepingSpaces: Boolean = false): List<String> {
    val words = arrayListOf(StringBuilder())
    for (character in name) {
        words.last().append(character)
        if (character in " -._") words.add(StringBuilder())
    }
    return words.map { if (keepingSpaces) it.toString() else it.trim().toString() }
}

/** Where the buildings of a street stand: as wide as their names need, as high as their share, in mixed order. */
private fun CosmosPainter.plots(node: Int): List<Plot> = streets[node] ?: run {
    val things = things(node)
    val count = things.size
    if (count == 0) return emptyList()
    val most = max(5, (width - 4) / count)
    val needs = things.map { thing ->
        val word = words(thing.name).maxOf { it.codePointCount(0, it.length) }
        clamp((max(word, 7) * letter + 2).toDouble(), 5.0, max(most, 14 * letter).toDouble())
    }
    val total = needs.sum()
    val room = (width - 4).toDouble()
    val squeeze = min(1.0, room / total)
    val extra = max(0.0, (room - total) / count)
    val widths = needs.map { max(4, floor(min(it * squeeze + extra, (30 + 4 * letter).toDouble()))) }
    val high = (street - max(10, line * 2 + 8)).toDouble()
    val biggest = things[0].bytes.toDouble()
    val plots = arrayOfNulls<Plot>(count)
    var x = max(1, (width - widths.sum()) / 2)
    for (index in things.indices.sortedWith(compareBy({ random(things[it].seed, 3) }, { it }))) {
        plots[index] = Plot(x, widths[index] - 1, max(5, whole(high * sqrt(things[index].bytes / biggest))))
        x += widths[index]
    }
    plots.map { it!! }.also { streets[node] = it }
}

/** The buildings of a neighbourhood, `scale` times as large as in its own scene. */
private fun CosmosPainter.drawBlock(x: Double, y: Double, scale: Double, node: Int, owner: Int?) {
    val ground = y + (street - midY) * scale
    val across = width * scale
    if (scale < 1) for (column in span(x, across * 0.44, width)) {
        tint(column, whole(ground), 0x8d95a6, 0.8, owner)
        if (across > 20) tint(column, whole(ground) + 1, 0x252a36, 0.8, owner)
    }
    val plots = plots(node)
    things(node).forEachIndexed { index, thing ->
        val plot = plots[index]
        val left = whole(x + (plot.x - midX) * scale)
        val right = max(left + 1, whole(x + (plot.x + plot.width - midX) * scale))
        val up = max(1, whole(plot.height * scale))
        if (thing.isFolder) drawHouse(left, right - left, whole(ground), up, thing.seed, owner ?: index, wall = wall(thing.seed), floors = floorShares(thing.node))
        else drawHouse(left, right - left, whole(ground), up, thing.seed, owner ?: index, Kind.of(thing.name))
    }
}

internal fun CosmosPainter.drawNeighbourhood(node: Int) {
    val ground = street
    val seed = seed(node)
    val plots = plots(node)
    val shell = shell
    drawDusk(ground, seed)
    var x = 3
    while (x < width) {
        if (random(x, seed) < 0.5) drawTree(x, ground, seed) else drawLamp(x, ground)
        x += 15 + floor(random(seed, x) * 9)
    }
    drawBlock(midX, midY, 1.0, node, null)
    things(node).forEachIndexed { index, thing ->
        val plot = plots[index]
        val columns = max(0, plot.x) until max(0, min(width, plot.x + plot.width))
        for (column in columns) owners[ground * width + column] = index.toShort()
        // The size stands above whatever is on the roof.
        var top = max(0, ground - plot.height)
        for (row in max(0, top - 8) until top) {
            if (columns.any { !backdrop[row * width + it] && owners[row * width + it].toInt() != index }) { top = row; break }
        }
        val center = plot.x + plot.width.toDouble() / 2
        tags.add(CosmosPicture.Tag(index, center, (ground + 2).toDouble(), plot.width.toDouble(), isCentered = true, wraps = true, sizeY = max(0, top - line).toDouble()))
        if (thing.isFolder) addDoor(
            index, center, ground - plot.height.toDouble() / 2, shell.x + shell.width.toDouble() / 2, shell.ground - shell.height.toDouble() / 2,
            plot.width.toDouble() / shell.width, plot.height.toDouble() / shell.height,
        )
    }
    drawCar(floor(width * 0.2), ground, 0xb8483f)
    drawCar(floor(width * 0.63), ground, 0x4f79b0)
}

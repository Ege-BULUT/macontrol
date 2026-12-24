package dev.macontrol.cosmos

import dev.macontrol.core.Area
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min

// Building, floor, flat and room: a doll's house cut open, where every box holds the boxes inside it. See CosmosHouse.swift.

/** Both ends included. `isOnShelf`: it stands on a shelf, not on the floor of the room. */
internal class Box(val x0: Int, val y0: Int, val x1: Int, val y1: Int, val isOnShelf: Boolean = false) {
    val width get() = x1 - x0 + 1
    val height get() = y1 - y0 + 1
}

internal class Shell(val x: Int, val width: Int, val height: Int, val ground: Int)

private val SLABS = intArrayOf(0xd9d0bd, 0xb5ac9a, 0x8f8778, 0x6f6a62)
private val BOOKS = intArrayOf(0xc9564a, 0x4f8ab0, 0xd9b45a, 0x6aa070, 0xe4dccb)
private val PAINTINGS = intArrayOf(0x5c93b8, 0x7fa86a, 0xb86a5c)
private val CHESTS = intArrayOf(0x8c5a3c, 0x6d7d4c, 0x4c6a8c, 0x8a4f5a)
private val PARCELS = intArrayOf(0xb8925e, 0xa9814f, 0xc7a66f)
private val PAPERS = intArrayOf(0x6b5a4a, 0x4f6472, 0x5d6a52, 0x70555c, 0x5a5878, 0x7a6a50)
private val CRATES = intArrayOf(0xa9814f, 0x8f6b40, 0xb8925e)
private val RACKS = intArrayOf(0x36424f, 0x2c3743, 0x414e5c)
private val BLANKETS = intArrayOf(0x7fa6c9, 0xb0707a, 0x9ab089)
private val SOFAS = intArrayOf(0x3f7a78, 0x9a5a48, 0x5a6a9a)

/** The cut-open building; the names of its floors stand to the right of it. */
internal val CosmosPainter.shell: Shell
    get() {
        val names = min(24.0 * letter, width * 0.3)
        val across = floor(min(width - names - 8, height * 1.8))
        return Shell(max(3, floor((width - names - across) / 2)), across, height - 12, height - 3)
    }

private val CosmosPainter.full get() = Box(3, 3, width - 3, height - 3)

/** How the height of a building is shared by its floors, each high enough for a line of text. */
internal fun CosmosPainter.floorShares(node: Int): List<Double> = floors(node) {
    val things = things(node)
    val total = things.fold(0.0) { sum, thing -> sum + thing.bytes.toDouble() }
    if (things.isEmpty()) return@floors emptyList()
    val least = min(0.9 / things.size, (line + 2) / (height * 0.8))
    val shares = things.map { max(least, it.bytes / total) }
    val excess = shares.sum() - 1
    val room = shares.fold(0.0) { sum, share -> sum + max(0.0, share - least) }
    shares.map { it - excess * max(0.0, it - least) / (if (room > 0) room else 1.0) }
}

/** The places of a folder's things in a box, as shares of it: floors on top of each other, a few flats side by side, more of them in a patchwork. */
private fun CosmosPainter.places(node: Int, scale: CosmosScale): List<Area> {
    if (scale == CosmosScale.BUILDING) return areas(CosmosPainter.Arrangement.FLOORS, node) {
        var y = 1.0
        floorShares(node).map { y -= it; Area(0.0, y, 1.0, it) }
    }
    return areas(CosmosPainter.Arrangement.ROOMS, node) {
        val things = things(node)
        val total = things.fold(0.0) { sum, thing -> sum + thing.bytes.toDouble() }
        val least = if (things.size <= 2) 0.16 else 0.03
        val shares = things.map { max(least, it.bytes / total) }
        val sum = shares.sum()
        if (things.size > 2) return@areas areas(shares, Area(0.0, 0.0, 2.0, 1.0)).map { Area(it.x / 2, it.y, it.width / 2, it.height) }
        var x = 0.0
        shares.map { Area(x, 0.0, it / sum, 1.0).also { place -> x += place.width } }
    }
}

private fun CosmosPainter.box(area: Area, box: Box): Box {
    val x0 = whole(box.x0 + area.x * box.width)
    val y0 = whole(box.y0 + area.y * box.height)
    return Box(
        x0, y0, max(x0, whole(box.x0 + (area.x + area.width) * box.width) - 2), max(y0, whole(box.y0 + (area.y + area.height) * box.height) - 2),
        area.y + area.height < 0.99,
    )
}

private fun CosmosPainter.addDoor(thing: Int, box: Box, inner: Box) = addDoor(
    thing, (box.x0 + box.x1 + 1).toDouble() / 2, (box.y0 + box.y1 + 1).toDouble() / 2, (inner.x0 + inner.x1 + 1).toDouble() / 2,
    (inner.y0 + inner.y1 + 1).toDouble() / 2, box.width.toDouble() / inner.width, box.height.toDouble() / inner.height,
)

// Scenes

internal fun CosmosPainter.drawBuilding(node: Int) {
    val shell = shell
    val seed = seed(node)
    val color = wall(seed)
    val things = things(node)
    val right = shell.x + shell.width - 1
    val ground = shell.ground
    val shaft = 5
    drawDusk(ground, seed(parent(node)), hasMoon = false)
    val roof = ground - shell.height
    fill(shell.x - 1, roof, shell.width + 2, shell.height, mix(color, 0x050a14, 0.25))
    fill(shell.x - 2, roof - 1, shell.width + 4, 2, mix(color, 0xffffff, 0.2))
    for (x in shell.x + 3 until shell.x + (shell.width + 1) / 2 step 5) drawTree(x, roof - 1, seed)
    drawHouse(shell.x + floor(shell.width * 0.62), max(5, floor(shell.width * 0.16)), roof - 1, 4, seed, null, wall = color)
    fill(shell.x, roof + 1, shaft, shell.height - 1, 0x161b28)
    for (y in roof + 1 until ground step 2) dot(shell.x + 2, y, 0x39445c)

    val inside = Box(shell.x + shaft + 1, roof + 1, right, ground)
    places(node, CosmosScale.BUILDING).forEachIndexed { index, place ->
        val box = box(place, inside)
        val high = box.height
        val hasTwoLines = high >= line * 2
        fill(shell.x, box.y1 + 1, shell.width, 1, mix(color, 0xffffff, 0.32), index)
        fill(shell.x, box.y0, shaft, high, 0x161b28, index)
        drawHome(box, things[index], CosmosScale.BUILDING, index, 0)
        tags.add(CosmosPicture.Tag(
            index, (right + 4).toDouble(), box.y0 + high.toDouble() / 2 - (if (hasTwoLines) line else line / 2), (width - right - 5).toDouble(),
            isOneLine = !hasTwoLines, tick = (right + 2).toDouble(),
        ))
        if (things[index].isFolder) addDoor(index, box, full)
    }
    fill(shell.x + shell.width / 2 - 2, ground - 1, 5, 1, 0xffd98a)
    drawTree(1, ground, seed)
    drawLamp(min(width - 3, right + 6), ground)
}

internal fun CosmosPainter.drawInside(node: Int, scale: CosmosScale) {
    val things = things(node)
    val slab = SLABS[0]
    if (scale == CosmosScale.ROOM) {
        furnish(Box(1, 1, width - 2, height - 2), seed(node), null, false, null)
        fill(0, 0, width, 1, slab)
        fill(0, 0, 1, height, slab)
        fill(width - 1, 0, 1, height, slab)
        fill(0, height - 2, width, 2, 0x5e4230)
    } else {
        fill(0, 0, width, height, slab)
    }
    backdrop.fill(false)
    places(node, scale).forEachIndexed { index, place ->
        val box = box(place, full)
        drawHome(box, things[index], scale, index, 0)
        if (scale == CosmosScale.ROOM) for (y in box.y0..min(box.y1, height - 1)) for (x in box.x0..min(box.x1, width - 1)) owners[y * width + x] = index.toShort()
        tags.add(CosmosPicture.Tag(
            index, (box.x0 + 1).toDouble(), (box.y0 + 1).toDouble(), (box.x1 - box.x0 - 1).toDouble(), isOnThing = true, height = box.height.toDouble(), hasPlate = true,
        ))
        if (things[index].isFolder) addDoor(index, box, full)
    }
}

// What is in the boxes

/** One thing in its box: a file is a furnished room, a folder is cut open again as long as there is space. */
private fun CosmosPainter.drawHome(box: Box, thing: CosmosThing, scale: CosmosScale, owner: Int, depth: Int) {
    if (box.width < 1 || box.height < 1) return
    if (scale == CosmosScale.ROOM) return drawCrate(box, thing, owner)
    val inner = if (thing.isFolder) things(thing.node) else emptyList()
    if (inner.isEmpty() || box.width < 12 || box.height < 6 || depth > 2) return furnish(box, thing.seed, owner, thing.isFolder, if (thing.isFolder) null else Kind.of(thing.name))
    val next = scale.closer(1)
    if (scale == CosmosScale.FLAT) furnish(box, thing.seed, owner, false, null) else fill(box.x0, box.y0, box.width, box.height, SLABS[min(3, depth + 1)], owner)
    for ((place, home) in places(thing.node, next).zip(inner)) drawHome(box(place, box), home, next, owner, depth + 1)
}

/** A folder in a room is a chest, a file is a parcel. It is as big as it can be and stands on the floor or a shelf. */
private fun CosmosPainter.drawCrate(box: Box, thing: CosmosThing, owner: Int) {
    val across = max(1, whole(box.width * 0.86))
    val up = max(1, whole(min(box.height * 0.8, across * 0.75)))
    val x = box.x0 + ((box.width - across) shr 1)
    val y = box.y1 - up + 1
    val color = if (thing.isFolder) CHESTS[thing.seed % 4] else PARCELS[thing.seed % 3]
    if (box.isOnShelf) fill(box.x0 - 1, box.y1 + 1, box.width + 2, 1, 0x8a5f3f, owner)
    fill(x, y, across, up, color, owner)
    if (up > 2) {
        fill(x, y, across, 1, mix(color, 0xffffff, 0.3), owner)
        if (across > 3) fill(x + across - 1, y, 1, up, mix(color, 0, 0.35), owner)
    }
    if (up <= 3 || across <= 4) return
    if (thing.isFolder) {
        val lid = y + floor(up * 0.36)
        fill(x, lid, across, 1, mix(color, 0, 0.45), owner)
        fill(x + (across shr 1) - 1, lid, 2, 2, 0xe8c866, owner)
    } else {
        fill(x + floor(across * 0.44), y, max(1, floor(across * 0.12)), up, mix(color, 0xffffff, 0.35), owner)
    }
}

/** A room seen from the side: wall, lamp, pictures, and furniture: a home's, or for the kind of file in it. */
private fun CosmosPainter.furnish(box: Box, seed: Int, owner: Int?, isHome: Boolean, kind: Kind?) {
    if (box.width < 3 || box.height < 3) return fill(box.x0, box.y0, box.width, box.height, 0x8a6f52, owner)
    val center = (box.x0 + box.x1 + 1).toDouble() / 2
    val wall = PAPERS[seed % 6]
    val lit = mix(wall, 0xffdf9a, 0.3)
    val dark = mix(wall, 0x0a0d16, 0.45)
    val reach = max(box.width * 0.62, box.height.toDouble())
    for (y in box.y0..box.y1) for (x in box.x0..box.x1) dot(x, y, mix(lit, dark, clamp(hypot(x + 0.5 - center, (y - box.y0) * 1.25) / reach, 0.0, 1.0)), owner)
    // Everything is built from squares of this size, so it grows with the room.
    val unit = max(1, whole(min(box.height.toDouble() / 17, box.width.toDouble() / 15)))
    val across = box.width / unit
    val up = box.height / unit
    val left = box.x0 + ((box.width - across * unit) shr 1)
    val top = box.y1 + 1 - up * unit
    val ground = up - 1
    fun put(x: Int, y: Int, width: Int, height: Int, color: Int) = fill(left + x * unit, top + y * unit, width * unit, height * unit, color, owner)

    fill(floor(center), box.y0, max(1, unit shr 1), unit * 2, 0x2a2a30, owner)
    fill(floor(center) - unit + (unit shr 1), box.y0 + unit, unit * 2 - 1, unit, 0xfff0c0, owner)
    if (up < 6 || !isHome && kind == null) return
    if (up > 10 && across > 14) {
        var x = 4
        while (x + 6 < across - 2) {
            val chance = random(seed, x, 7)
            if (abs(x + 2 - (across shr 1)) >= 4) {
                if (chance < 0.5) {
                    put(x, 3, 6, 5, 0xe8dcc0)
                    put(x + 1, 4, 4, 3, 0x1a2c4c)
                    put(x + 3, 4, 1, 3, 0xe8dcc0)
                    put(x + 1 + floor(chance * 6), 4, 1, 1, 0xffeebd)
                } else if (chance < 0.8) {
                    put(x, 4, 4, 3, 0xd9c48e)
                    put(x + 1, 5, 2, 1, PAINTINGS[x % 3])
                }
            }
            x += 11 + floor(random(seed, x, 2) * 9)
        }
    }
    // One piece beside the other until the room is full. A piece that doesn't fit is skipped.
    var x = 1
    var count = 0
    fun place(width: Int, draw: (Int) -> Unit) {
        if (x + width > across - 1) return
        draw(x)
        x += width + 1 + floor(random(seed, x) * 3)
    }
    fun shelf(x: Int, high: Int) {
        put(x, ground - high + 1, 4, high, 0x5a3f2c)
        for (y in ground - high + 2..ground step 2) for (b in 0 until 4) put(x + b, y, 1, 1, BOOKS[floor(random(x + b, y, seed) * 5)])
    }
    if (kind != null && kind != Kind.OTHER) {
        while (x + 3 < across && count < 60) {
            count++
            when (kind) {
                Kind.VIDEO -> place(4) {
                    put(it, ground - 1, 4, 2, 0x6e2f38)
                    put(it, ground - 3, 1, 2, 0x8a3f49)
                }
                Kind.IMAGE -> place(7) {
                    val high = min(5, up - 5)
                    put(it, ground - high - 1, 6, high, 0xd9c48e)
                    put(it + 1, ground - high, 4, max(1, high - 2), PAINTINGS[count % 3])
                    put(it + 1, ground - 1, 1, 2, 0x6a4a34)
                    put(it + 4, ground - 1, 1, 2, 0x6a4a34)
                }
                Kind.AUDIO -> place(5) {
                    put(it, ground - 4, 4, 5, 0x2b2430)
                    put(it + 1, ground - 3, 2, 1, 0x9a86c0)
                    put(it + 1, ground - 1, 2, 1, 0x9a86c0)
                }
                Kind.TEXT -> place(4) { shelf(it, min(up - 3, 8)) }
                else -> {
                    val high = 2 + floor(random(seed, count) * min(up - 4, 9))
                    place(4) {
                        val isArchive = kind == Kind.ARCHIVE
                        put(it, ground - high + 1, 4, high, (if (isArchive) CRATES else RACKS)[count % 3])
                        if (isArchive) put(it + 1, ground - high + 1, 1, high, 0xd9bd8c)
                        else for (y in 0 until high step 2) put(it + 1 + (count + y) % 2, ground - y, 1, 1, if (y % 4 != 0) 0x6fe0a0 else 0x7fc8ff)
                    }
                }
            }
        }
        return
    }
    while (x + 2 < across && count < 20) {
        count++
        when (floor(random(seed, count, 5) * 7)) {
            0 -> place(7) { // bed
                put(it, ground - 1, 7, 2, 0x8c5a3c)
                put(it, ground - 2, 7, 1, BLANKETS[seed % 3])
                put(it, ground - 3, 2, 1, 0xf0ece2)
            }
            1 -> place(6) { // sofa
                val color = SOFAS[seed % 3]
                put(it, ground - 1, 6, 2, color)
                put(it, ground - 3, 1, 2, mix(color, 0xffffff, 0.15))
                put(it + 5, ground - 3, 1, 2, mix(color, 0, 0.2))
                put(it + 1, ground - 2, 4, 1, mix(color, 0xffffff, 0.2))
            }
            2 -> place(5) { // table
                put(it, ground - 2, 5, 1, 0xa9764c)
                put(it, ground - 1, 1, 2, 0x7a5236)
                put(it + 4, ground - 1, 1, 2, 0x7a5236)
                put(it + 2, ground - 3, 1, 1, 0xff9f7a)
            }
            3 -> if (up > 7) place(4) { shelf(it, min(up - 3, 7)) }
            4 -> place(2) { // plant
                put(it, ground, 2, 1, 0xb0693f)
                put(it, ground - 2, 2, 2, 0x4f9a5c)
                put(it, ground - 3, 1, 1, 0x6ab872)
            }
            5 -> if (up > 9) place(4) { // door
                put(it, ground - 8, 4, 9, 0x3a2a20)
                put(it + 1, ground - 7, 2, 7, 0x6a4a34)
                put(it + 2, ground - 4, 1, 1, 0xe8c866)
            }
            else -> place(4) { // television
                put(it, ground - 1, 4, 2, 0x4a3b30)
                put(it, ground - 4, 4, 3, 0x15181f)
                put(it + 1, ground - 3, 2, 1, 0x6fb8e8)
            }
        }
    }
}

package dev.macontrol

import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import dev.macontrol.map.LayoutKey
import dev.macontrol.map.MapLayout
import dev.macontrol.map.MapStyle
import dev.macontrol.map.MapTrip
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI

class MapTest {
    private val tree = ScanTree("/storage")
    private val folders = List(3) { a -> tree.add(0, "folder $a", 0, Flag.FOLDER) }
    private val inner = folders.map { folder -> List(4) { b -> tree.add(folder, "inner $b", 0, Flag.FOLDER).also { node -> repeat(30) { tree.add(node, "file $it", 1000L * (it + 1) * (b + 1)) } } } }
    init { tree.finish() }

    private fun layout(style: MapStyle, focus: Int = 0) = MapLayout.build(tree, LayoutKey(0, focus, style, 390, 400, 2.6))

    @Test fun aSunburstSharesTheCircleBySize() {
        val map = layout(MapStyle.SUNBURST)
        assertEquals(2 * PI, map.topLevel.sumOf { map.elements[it].end - map.elements[it].start }, 1e-6)
        for (element in map.elements) {
            assertEquals(element.bytes.toDouble() / tree.size(0), (element.end - element.start) / (2 * PI), 1e-6)
            for (child in element.children) assertTrue(map.elements[child].start >= element.start - 1e-9 && map.elements[child].end <= element.end + 1e-9)
        }
    }

    @Test fun aTreemapKeepsEveryTileInItsFolder() {
        val map = layout(MapStyle.TREEMAP)
        for (element in map.elements) for (child in element.children) {
            val tile = map.elements[child].tile
            assertTrue(tile.x >= element.tile.x - 0.01 && tile.y >= element.tile.y - 0.01 && tile.maxX <= element.tile.maxX + 0.01 && tile.maxY <= element.tile.maxY + 0.01)
        }
    }

    /** The bug it catches: the app ends when its window is made very low. */
    @Test fun everySizeCanBeDrawn() {
        for (style in MapStyle.entries) for (focus in listOf(0, folders[0], inner[0][0])) for (size in 0..160 step 3)
            for ((width, height) in listOf(size to 400, 400 to size, size to size)) MapLayout.build(tree, LayoutKey(0, focus, style, width, height, 2.6))
    }

    /** The bug it catches: a tap opens another folder than the one under the finger. */
    @Test fun aTapFindsWhatIsDrawnThere() {
        val map = layout(MapStyle.TREEMAP)
        for ((index, element) in map.elements.withIndex()) if (element.children.isEmpty()) assertEquals(index, map.element((element.tile.x + element.tile.maxX) / 2, (element.tile.y + element.tile.maxY) / 2))
    }

    @Test fun aTripGoesOutToTheSharedFolderAndIn() {
        val trip = MapTrip(MapTrip.Position.at(inner[0][1]), inner[2][3], tree)
        val stops = (0..400).map { trip.position(trip.duration * it / 400) }.flatMap { if (it.way <= 0.02) listOf(it.outer) else if (it.way >= 0.98) listOf(it.inner) else emptyList() }
        assertEquals(listOf(inner[0][1], folders[0], 0, folders[2], inner[2][3]), stops.fold(emptyList<Int>()) { all, stop -> if (all.lastOrNull() == stop) all else all + stop })
        // The bug it catches: the map jumps between two frames.
        var last = trip.position(0.0)
        for (step in 1..400) {
            val next = trip.position(trip.duration * step / 400)
            if (next.outer == last.outer && next.inner == last.inner) assertTrue(kotlin.math.abs(next.way - last.way) < 0.05)
            last = next
        }
    }

    @Test fun aTripCanTurnBackHalfway() {
        val there = MapTrip(MapTrip.Position.at(0), folders[1], tree)
        val half = there.position(there.duration / 2)
        val back = MapTrip(half, 0, tree)
        assertEquals(half.way, back.position(0.0).way, 1e-9)
        assertEquals(0, back.position(back.duration).inner)
    }
}

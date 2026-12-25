package dev.macontrol

import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import dev.macontrol.cosmos.CosmosFall
import dev.macontrol.cosmos.CosmosPainter
import dev.macontrol.cosmos.CosmosZoom
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The Kotlin painter draws what the Swift one draws. `CosmosAndroidTests.swift` writes and checks the same files. */
class CosmosTest {
    private val lines = javaClass.getResource("/cosmos-tree.txt")!!.readText().trimEnd('\n').split('\n')
    private val way = lines[0].split(' ').map { it.toInt() }
    private val tree = tree()

    private fun tree() = ScanTree("/storage").apply {
        for (line in lines.drop(1)) {
            val (parent, folder, bytes, name) = line.split('\t')
            add(parent.toInt(), name, bytes.toLong(), if (folder == "1") Flag.FOLDER else 0)
        }
        finish()
    }

    private fun picture(node: Int, tree: ScanTree = this.tree) = CosmosPainter.picture(tree, node, 104, 92, 4, 8)

    @Test fun everySceneIsTheSameAsOnTheMac() {
        val expected = javaClass.getResource("/cosmos-pixels.bin")!!.readBytes()
        val report = way.mapIndexedNotNull { index, node ->
            val picture = picture(node)
            var colors = 0
            var owners = 0
            for (pixel in picture.colors.indices) {
                val at = (index * picture.colors.size + pixel) * 4
                fun byte(offset: Int) = expected[at + offset].toInt() and 255
                // The last digit of a sine differs between the two systems; one step of a colour is as far as that goes.
                val color = picture.colors[pixel]
                if (maxOf(kotlin.math.abs((color shr 16) - byte(0)), kotlin.math.abs((color shr 8 and 255) - byte(1)), kotlin.math.abs((color and 255) - byte(2))) > 1) colors++
                if (picture.owners[pixel] + 1 != byte(3)) owners++
            }
            if (colors + owners > 0) "${picture.scale.title}: $colors colours, $owners owners" else null
        }
        assertEquals("", report.joinToString("\n"))
    }

    /** Every way to leave, at every scale: the mean colour of every 8 by 8 pixels, as `CosmosAndroidTests.swift` wrote it. */
    @Test fun everyRemovalSceneIsTheSameAsOnTheMac() {
        val expected = javaClass.getResource("/cosmos-scenes.bin")!!.readBytes()
        val report = ArrayList<String>()
        var at = 0
        for (level in 0 until 12) for ((isFolder, count) in listOf(true to 1, false to 1, false to 6)) {
            val tree = tree()
            val old = picture(way[level], tree)
            val gone = old.things.indices.filter { old.things[it].node >= 0 && tree.isExpandable(old.things[it].node) == isFolder }.take(count)
            if (gone.isEmpty()) continue
            for (index in gone) tree.remove(old.things[index].node)
            val fall = CosmosFall(old, picture(way[level], tree), gone, 7 + level * 5)
            assertArrayEquals(old.colors, fall.frame(0.0))
            assertArrayEquals(picture(way[level], tree).colors, fall.frame(fall.seconds))
            for (step in 1..8) {
                val pixels = fall.frame(fall.seconds * step / 8.5)
                var worst = 0
                for (top in 0 until 88 step 8) for (left in 0 until 104 step 8) for (shift in intArrayOf(16, 8, 0)) {
                    var sum = 0
                    for (y in top until top + 8) for (x in left until left + 8) sum += pixels[y * 104 + x] shr shift and 255
                    worst = maxOf(worst, kotlin.math.abs(sum / 64 - (expected[at++].toInt() and 255)))
                }
                if (worst > 3) report.add("${old.scale.title}, ${fall.targets[0].act}, ${gone.size} things, step $step: off by $worst")
            }
        }
        assertEquals("", report.joinToString("\n"))
        assertEquals(expected.size, at)
    }

    @Test fun aZoomStartsOutsideAndEndsInside() {
        for ((outer, inner) in way.zipWithNext()) {
            val zoom = CosmosZoom(picture(outer), picture(inner), inner)
            assertArrayEquals(picture(outer).colors, zoom.frame(0.0))
            assertArrayEquals(picture(inner).colors, zoom.frame(1.0))
            assertTrue(picture(outer).doors.any { it.thing == picture(outer).things.indexOfFirst { thing -> thing.node == inner } })
        }
    }
}

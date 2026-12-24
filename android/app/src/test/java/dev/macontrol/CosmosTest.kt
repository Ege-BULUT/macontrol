package dev.macontrol

import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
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
    private val tree = ScanTree("/storage").apply {
        for (line in lines.drop(1)) {
            val (parent, folder, bytes, name) = line.split('\t')
            add(parent.toInt(), name, bytes.toLong(), if (folder == "1") Flag.FOLDER else 0)
        }
        finish()
    }

    private fun picture(node: Int) = CosmosPainter.picture(tree, node, 104, 92, 4, 8)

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

    @Test fun aZoomStartsOutsideAndEndsInside() {
        for ((outer, inner) in way.zipWithNext()) {
            val zoom = CosmosZoom(picture(outer), picture(inner), inner)
            assertArrayEquals(picture(outer).colors, zoom.frame(0.0))
            assertArrayEquals(picture(inner).colors, zoom.frame(1.0))
            assertTrue(picture(outer).doors.any { it.thing == picture(outer).things.indexOfFirst { thing -> thing.node == inner } })
        }
    }
}

package dev.macontrol

import dev.macontrol.core.Contents
import dev.macontrol.core.Copies
import dev.macontrol.core.CopyFinder
import dev.macontrol.core.CopyGroup
import dev.macontrol.core.ScanTree
import dev.macontrol.core.Scanner
import dev.macontrol.core.Stamp
import dev.macontrol.safety.Outcome.State
import dev.macontrol.safety.Protected
import dev.macontrol.safety.Trash
import dev.macontrol.safety.TrashItem
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.RandomAccessFile
import java.nio.file.Files
import java.nio.file.Path
import java.util.concurrent.CancellationException
import kotlin.concurrent.thread

/** Everything happens in a temporary folder. */
class CopiesTest {
    @get:Rule val temporary = TemporaryFolder()
    private lateinit var storage: Path
    private lateinit var trash: Trash

    @Before fun make() {
        val root = temporary.root.toPath().toRealPath()
        storage = Files.createDirectory(root.resolve("storage"))
        trash = Trash(Protected(listOf(storage)), root.resolve("app/journal.jsonl"))
    }

    /** `changed` is the place of one byte that differs. */
    private fun file(path: String, size: Int = 200_000, changed: Int? = null, date: Long = 1_700_000_000_000): Path {
        val file = storage.resolve(path)
        Files.createDirectories(file.parent)
        val bytes = ByteArray(size) { (it * 31).toByte() }
        if (changed != null) bytes[changed] = (bytes[changed] + 1).toByte()
        file.toFile().writeBytes(bytes)
        file.toFile().setLastModified(date)
        return file
    }

    private fun find(): List<List<String>> {
        val tree = ScanTree(storage.toString())
        Scanner().scan(storage, tree, 0)
        tree.finish()
        return CopyFinder(tree).find().groups.map { group -> group.files.map { tree.filePath(it).removePrefix("$storage/") } }
    }

    /** The bug it catches: every file of a group ticked, and all of them go. */
    @Test fun aGroupNeverLosesItsLastFile() {
        val copies = Copies(listOf(CopyGroup(listOf(1, 2, 3), 10), CopyGroup(listOf(4, 5), 100)), 0)
        assertEquals(120L, copies.extra)
        assertEquals(setOf(2, 3, 5), copies.suggested)
        assertEquals(listOf(1 to 2, 3 to 2, 5 to 4), copies.chosen(setOf(1, 3, 5)))
        assertEquals(emptyList<Pair<Int, Int>>(), copies.chosen(setOf(1, 2, 3, 4, 5)))
        val left = copies.without { it == 1 || it == 4 }
        assertEquals(listOf(listOf(2, 3)), left.groups.map { it.files })
    }

    private fun item(path: Path, copy: Path) = TrashItem(path, Stamp.of(path)!!, Contents.of(path), copy = copy)

    @Test fun groupsFilesWithTheSameBytesAndSuggestsTheFiledOne() {
        file("Download/trip.jpg")
        file("Download/older.jpg", date = 1_650_000_000_000)
        file("Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images/IMG-1.jpg", date = 1_600_000_000_000)
        file("DCIM/Camera/trip (1).jpg", date = 1_600_000_000_000)
        file("Pictures/trip.jpg")
        file("Pictures/longer.jpg", 200_001)
        file("Pictures/small.jpg", 5000)
        file("Download/small.jpg", 5000)
        assertEquals(listOf(listOf("Pictures/trip.jpg", "DCIM/Camera/trip (1).jpg", "Download/older.jpg", "Download/trip.jpg", "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images/IMG-1.jpg")), find())
    }

    /** The bug it catches: two long videos, and nothing moves on the screen until both are read. */
    @Test fun saysHowFarItIs() {
        file("DCIM/a.mp4", 20_000_000)
        file("DCIM/b.mp4", 20_000_000)
        val tree = ScanTree(storage.toString())
        Scanner().scan(storage, tree, 0)
        tree.finish()
        val told = ArrayList<Long>()
        CopyFinder(tree).find { done, of -> told.add(done); assertEquals(40_000_000L, of) }
        assertEquals(0L, told.first())
        assertEquals(40_000_000L, told.last())
        assertTrue("$told", told.size > 4 && told == told.sorted())
        var asked = 0
        assertThrows(CancellationException::class.java) { CopyFinder(tree) { ++asked > 5 }.find() }
    }

    /** Same size, same start and same end: only reading everything tells them apart. */
    @Test fun aDifferenceInTheMiddleCounts() {
        file("DCIM/a.mp4", 3_000_000)
        file("DCIM/b.mp4", 3_000_000, changed = 1_500_000)
        file("DCIM/c.mp4", 3_000_000, changed = 2_999_999)
        assertEquals(emptyList<List<String>>(), find())
    }

    @Test fun leavesOutWhatIsHiddenAndWhatIsInTheTrash() {
        file("DCIM/a.jpg")
        file("DCIM/.thumbnails/a.jpg")
        file("Pictures/.a.jpg")
        file("${Trash.FOLDER}/2026/a.jpg")
        file("Game/cache/a.jpg")
        file("\$RECYCLE.BIN/a.jpg")
        file("site/.git/HEAD", 10)
        file("site/pictures/a.jpg")
        file("web/node_modules/a.jpg")
        file("DCIM/a.so")
        file("Android/media/com.whatsapp/WhatsApp/Databases/a.jpg")
        assertEquals(emptyList<List<String>>(), find())
    }

    @Test fun areCopiesReadsEveryByteAndNeedsTwoFiles() {
        val step = 1 shl 20
        val (one, two) = file("a", 2 * step + 5) to file("b", 2 * step + 5)
        assertTrue(CopyFinder.areCopies(one, two))
        assertFalse(CopyFinder.areCopies(one, one))
        assertFalse(CopyFinder.areCopies(one, Files.createLink(storage.resolve("name"), one)))
        assertFalse(CopyFinder.areCopies(one, Files.createSymbolicLink(storage.resolve("link"), two)))
        assertFalse(CopyFinder.areCopies(one, storage.resolve("missing")))
        assertFalse(CopyFinder.areCopies(one, file("c", 2 * step + 5, changed = 2 * step + 4)))
        assertTrue(CopyFinder.areCopies(file("e", step), file("f", step)))
        assertTrue(CopyFinder.areCopies(file("g", 0), file("h", 0)))
    }

    /** Without the last look: the file that stays is deleted while both are read, and the other one goes as well. */
    @Test fun aFileDeletedDuringTheComparisonIsNoCopy() {
        val files = listOf("one.bin", "two.bin").map { name -> storage.resolve(name).also { path -> RandomAccessFile(path.toFile(), "rw").use { it.setLength(3_000_000_000) } } }
        val other = thread { Thread.sleep(50); Files.delete(files[1]) }
        assertFalse(CopyFinder.areCopies(files[0], files[1]))
        other.join()
        assertTrue(Files.exists(files[0]))
    }

    /** The bug it catches: the last copy goes, because the one that was to stay changed or went away after the scan. */
    @Test fun aFileGoesOnlyWhileItsCopyIsThere() {
        val stays = file("DCIM/a.jpg")
        val copies = listOf(file("Download/a.jpg"), file("Download/b.jpg"), file("Download/c.jpg"), file("Download/d.jpg"))
        assertEquals(State.TRASHED, trash.remove(listOf(item(copies[0], stays))).outcomes.single().state)
        val inTrash = trash.history().single().trashed
        assertEquals("A copy in the Trash", State.NOT_MOVED, trash.remove(listOf(item(copies[1], inTrash))).outcomes.single().state)
        // Two that name each other: the first goes, and then the second has no copy left.
        assertEquals(listOf(State.TRASHED, State.NOT_MOVED), trash.remove(listOf(item(copies[1], copies[2]), item(copies[2], copies[1]))).outcomes.map { it.state })
        file("DCIM/a.jpg", changed = 100_000)
        for (isPermanent in listOf(false, true)) {
            val outcome = trash.remove(listOf(item(copies[3], stays)), isPermanent).outcomes.single()
            assertEquals(State.NOT_MOVED, outcome.state)
            assertEquals("a.jpg, which was to stay, is no longer an exact copy of it", outcome.message)
        }
        assertTrue(Files.exists(copies[2]) && Files.exists(copies[3]) && Files.exists(stays))
    }
}

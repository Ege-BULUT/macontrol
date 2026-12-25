package dev.macontrol

import dev.macontrol.core.Contents
import dev.macontrol.core.Copies
import dev.macontrol.core.CopyFinder
import dev.macontrol.core.CopyGroup
import dev.macontrol.core.ScanTree
import dev.macontrol.core.Scanner
import dev.macontrol.core.Stamp
import dev.macontrol.safety.Entry
import dev.macontrol.safety.Outcome.State
import dev.macontrol.safety.Protected
import dev.macontrol.safety.Trash
import dev.macontrol.safety.TrashItem
import dev.macontrol.safety.toRemove
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.nio.file.Files
import java.nio.file.Path
import java.util.concurrent.CancellationException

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

    private fun scan() = ScanTree(storage.toString()).also { Scanner().scan(storage, it, 0); it.finish() }

    private fun find(): List<List<String>> {
        val tree = scan()
        return CopyFinder(tree).find().groups.map { group -> group.files.map { tree.filePath(it).removePrefix("$storage/") } }
    }

    /** The bug it catches: every file of a group ticked, and all of them go. */
    @Test fun aGroupNeverLosesItsLastFile() {
        for (index in 1..5) file("$index", 10)
        val tree = scan()
        val copies = Copies(tree, listOf(CopyGroup(listOf(1, 2, 3), 10), CopyGroup(listOf(4, 5), 100)), 0)
        assertEquals(listOf(true, true, false), copies.groups[0].files.map { copies.groups[0].canTick(it, setOf(1, 2)) })
        assertTrue(copies.groups[1].canTick(5, setOf(1, 2, 3)))
        assertEquals(120L, copies.extra)
        assertEquals(setOf(2, 3, 5), copies.suggested)
        assertEquals(listOf(1 to 2, 3 to 2, 5 to 4), copies.chosen(setOf(1, 3, 5)))
        assertEquals(emptyList<Pair<Int, Int>>(), copies.chosen(setOf(1, 2, 3, 4, 5)))
        tree.remove(1)
        tree.remove(4)
        assertEquals(listOf(listOf(2, 3)), copies.left().groups.map { it.files })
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

    /** The bugs they catch: the alarm loses its sound, and the word "copyright" makes a file the one that goes. */
    @Test fun suggestsKeepingWhatThePhoneRingsWith() {
        file("Music/Morning.mp3", date = 1_600_000_000_000)
        file("Alarms/Morning.mp3")
        assertEquals(listOf(listOf("Alarms/Morning.mp3", "Music/Morning.mp3")), find())
    }

    @Test fun onlyAWholeWordNamesACopy() {
        file("Documents/The-Copyright-Act.pdf", date = 1_600_000_000_000)
        file("Documents/scan.pdf")
        file("Documents/act copy 2.pdf", date = 1_500_000_000_000)
        assertEquals(listOf(listOf("Documents/The-Copyright-Act.pdf", "Documents/scan.pdf", "Documents/act copy 2.pdf")), find())
    }

    /** Without the names of the files that stay, the Trash compares nothing, and nobody would notice. */
    @Test fun everyCopyGoesWithTheNameOfOneThatStays() {
        for (name in listOf("a", "b", "c")) file("DCIM/$name.jpg")
        for (name in listOf("x", "y")) file("Movies/$name.mp4", 300_000)
        val tree = scan()
        val copies = CopyFinder(tree).find()
        // Also when the one that macontrol would keep goes.
        val ticked = copies.groups.flatMapTo(HashSet()) { group -> group.files.filter { tree.name(it) != "b.jpg" && tree.name(it) != "y.mp4" } }
        val items = copies.toRemove(ticked)
        assertEquals(mapOf("a.jpg" to "b.jpg", "c.jpg" to "b.jpg", "x.mp4" to "y.mp4"), items.associate { it.path.fileName.toString() to it.copy?.fileName?.toString() })
        assertTrue(items.all { it.path.parent == it.copy?.parent })
        assertEquals(3, trash.remove(items).moved.size)
        assertEquals(setOf("DCIM/b.jpg", "Movies/y.mp4"), scan().let { left -> left.findAll(listOf("$storage/DCIM/b.jpg", "$storage/DCIM/a.jpg", "$storage/Movies/y.mp4", "$storage/none/x")).map { left.filePath(it).removePrefix("$storage/") }.toSet() })
    }

    /** A file that could not be read is told; one that is gone is not. */
    @Test fun countsWhatItCouldNotRead() {
        val files = listOf("a", "b", "c", "d").map { file("DCIM/$it.jpg") }
        val tree = scan()
        assertTrue(files[2].toFile().setReadable(false))
        Files.delete(files[3])
        val copies = CopyFinder(tree).find()
        assertEquals(listOf("a.jpg", "b.jpg"), copies.groups.single().files.map(tree::name))
        assertEquals(1, copies.unread)
        assertFalse(CopyFinder.areCopies(files[0], files[2]))
    }

    /**
     * Without the look after the move: in the moment between the comparison and the move another app takes the file that was
     * to stay, or writes a new version of this one, and hardcore mode deletes the only copy. `now` is asked in that moment.
     */
    @Test fun nothingIsDeletedThatChangedAtTheLastMoment() {
        for (isPermanent in listOf(true, false)) for (which in listOf("stays", "goes")) {
            val stays = file("DCIM/$which.jpg")
            val goes = file("Download/$which.jpg")
            var isLate = false
            val late = Trash(Protected(listOf(storage)), temporary.root.toPath().resolve("$which$isPermanent.jsonl")) {
                if (isLate) if (which == "stays") Files.deleteIfExists(stays) else goes.toFile().appendText("new")
                java.time.Instant.now()
            }
            val item = item(goes, stays)
            isLate = true
            val outcome = late.remove(listOf(item), isPermanent).outcomes.single()
            assertEquals("$which $isPermanent", State.NOT_MOVED, outcome.state)
            assertTrue(Files.exists(goes))
            assertEquals(emptyList<Path>(), late.history().map { it.path })
        }
        val goes = file("Download/b.jpg")
        assertEquals(State.DELETED, trash.remove(listOf(item(goes, file("DCIM/b.jpg"))), isPermanent = true).outcomes.single().state)
        assertFalse(Files.exists(goes))
    }

    /** Without it the sheet's Stop button does nothing. */
    @Test fun theStopButtonReachesTheTrash() {
        val removal = Removal(listOf(item(file("Download/a.jpg"), file("DCIM/a.jpg"))), isPermanent = false)
        removal.isStopped = true
        assertEquals("You stopped it", removal.carryOut(trash) {}.outcomes.single().message)
    }

    /** Without it: hundreds of large files, and no way to end it. */
    @Test fun stopLeavesTheRestWhereItIs() {
        val stays = file("DCIM/a.jpg")
        val copies = listOf("b", "c", "d").map { file("Download/$it.jpg") }
        var done = 0
        val report = trash.remove(copies.map { item(it, stays) }, isStopped = { done > 0 }) { done = it }
        assertEquals(listOf(null, "You stopped it", "You stopped it"), report.outcomes.map { it.message })
        // In the middle of the comparison, too.
        var asked = 0
        assertEquals("You stopped it", trash.remove(listOf(item(copies[2], stays)), isStopped = { asked++ > 0 }).outcomes.single().message)
        assertTrue(!Files.exists(copies[0]) && Files.exists(copies[1]) && Files.exists(copies[2]))
    }

    /** The bug it catches: two long videos, and nothing moves on the screen until both are read. */
    @Test fun saysHowFarItIs() {
        file("DCIM/a.mp4", 20_000_000)
        file("DCIM/b.mp4", 20_000_000)
        val tree = scan()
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

    /** Without the last look: one of them is deleted while both are read, and the only copy left goes as well. */
    @Test fun aFileDeletedDuringTheComparisonIsNoCopy() {
        for (which in 0..1) {
            val files = listOf(file("one.bin"), file("two.bin"))
            assertTrue(CopyFinder.areCopies(files[0], files[1]))
            assertFalse(CopyFinder.areCopies(files[0], files[1]) { Files.delete(files[which]) })
        }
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
            assertEquals("a.jpg, which was to stay, could not be read or is no longer an exact copy of it. Scan again", outcome.message)
        }
        assertTrue(Files.exists(copies[2]) && Files.exists(copies[3]) && Files.exists(stays))
    }

    /**
     * The bug it catches: an app writes to a file at the last moment and makes a new one at its place, so the first one can't
     * go back. It is whole in the Trash, but was called "partly deleted", without Undo and with the advice to empty the Trash.
     */
    @Test fun whatCannotGoBackAtTheLastMomentCanBeUndone() {
        val goes = storage.resolve("Download/a.jpg")
        repeat(200) {
            file("Download/a.jpg")
            var isLate = false
            var other: Thread? = null
            val late = Trash(Protected(listOf(storage)), temporary.root.toPath().resolve("late.jsonl")) {
                if (isLate) {
                    isLate = false
                    goes.toFile().appendText("new")
                    other = Thread {
                        while (Files.exists(goes)) if (Thread.interrupted()) return@Thread
                        try { Files.createFile(goes) } catch (_: java.io.IOException) {}
                    }.apply { isDaemon = true; start() }
                    Thread.sleep(5)
                }
                java.time.Instant.now()
            }
            val item = TrashItem(goes, Stamp.of(goes)!!, Contents.of(goes))
            isLate = true
            val outcome = late.remove(listOf(item), isPermanent = true).outcomes.single()
            // The app was too slow this time. It ends here, or it would take the file's place in a later round.
            if (outcome.state == State.NOT_MOVED) {
                other?.interrupt()
                other?.join()
                return@repeat
            }
            assertEquals("Something changed at the last moment. It is in the Trash, and History can put it back", outcome.message)
            assertEquals(Entry.State.IN_TRASH, late.history().first().state)
            Files.delete(goes)
            assertEquals(null, late.undo(late.history()).single { it.path == goes }.message)
            assertTrue(goes.toFile().readText(Charsets.ISO_8859_1).endsWith("new"))
            return
        }
        org.junit.Assert.fail("The other app never won")
    }

    /** Android writes a path into `.nomedia`: an empty Trash was "35 B" that come back when you empty it. */
    @Test fun theMarkerFileIsNotInTheTrash() {
        trash.remove(listOf(item(file("Download/a.jpg"), file("DCIM/a.jpg"))), isPermanent = true)
        storage.resolve(Trash.FOLDER).resolve(".nomedia").toFile().writeText("/storage/emulated/0/macontrol Trash")
        assertEquals(0L, trash.size())
    }
}

package dev.macontrol

import dev.macontrol.core.Contents
import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import dev.macontrol.core.Scanner
import dev.macontrol.core.Stamp
import dev.macontrol.safety.Entry
import dev.macontrol.safety.Outcome.State
import dev.macontrol.safety.Protected
import dev.macontrol.safety.Trash
import dev.macontrol.safety.TrashItem
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.nio.file.Files
import java.nio.file.Path
import kotlin.concurrent.thread

/** Everything happens in a temporary folder. */
class TrashTest {
    @get:Rule val temporary = TemporaryFolder()
    private lateinit var storage: Path
    private lateinit var journal: Path
    private lateinit var trash: Trash

    @Before fun make() {
        val root = temporary.root.toPath().toRealPath()
        storage = Files.createDirectory(root.resolve("storage"))
        journal = root.resolve("app/journal.jsonl")
        trash = Trash(Protected(listOf(storage)), journal)
    }

    private fun file(path: String, text: String = "x".repeat(100)): Path {
        val file = storage.resolve(path)
        Files.createDirectories(file.parent)
        return write(file, text)
    }

    private fun write(path: Path, text: String): Path = path.also { it.toFile().writeText(text) }

    private fun item(path: Path, idle: Long = 0) = TrashItem(path, Stamp.of(path)!!, Contents.of(path), idle = idle)

    @Test fun aFolderGoesToTheTrashAndComesBack() {
        val video = file("DCIM/Trip/a.mp4")
        file("DCIM/Trip/b.mp4")
        val report = trash.remove(listOf(item(video.parent)), agent = "Claude Code")
        assertEquals(State.TRASHED, report.outcomes.single().state)
        assertFalse(Files.exists(video.parent))
        assertEquals(200, trash.size())
        val entry = trash.history().single()
        assertEquals(Entry.State.IN_TRASH, entry.state)
        assertEquals("Claude Code", entry.agent)
        assertEquals(State.TRASHED, trash.undo(listOf(entry)).single().state)
        assertTrue(Files.exists(video))
        assertEquals(Entry.State.RESTORED, trash.history().single().state)
    }

    @Test fun twoItemsWithOneNameBothComeBack() {
        val files = listOf(file("A/note.txt", "one"), file("B/note.txt", "two"))
        trash.remove(files.map(::item))
        trash.undo(trash.history())
        assertEquals(listOf("one", "two"), files.map { it.toFile().readText() })
    }

    /** The bug it catches: something new at the path of a scanned item goes away in its place. */
    @Test fun aFileThatChangedSinceTheScanStays() {
        val file = file("Download/a.zip")
        val item = item(file)
        write(file, "something else now")
        val outcome = trash.remove(listOf(item)).outcomes.single()
        assertEquals(State.NOT_MOVED, outcome.state)
        assertTrue(Files.exists(file))
        assertTrue(trash.history().isEmpty())
    }

    @Test fun aFolderThatOnlyGotANewFileStillGoes() {
        val folder = file("Old/a.txt").parent
        val item = item(folder)
        file("Old/b.txt")
        assertEquals(State.TRASHED, trash.remove(listOf(item)).outcomes.single().state)
    }

    /** The bug it catches: photos taken since the scan are deleted for good with the folder they are in. */
    @Test fun hardcoreModeDeletesNoFolderThatChangedInside() {
        val folder = file("Trip/day 1/a.jpg").parent.parent
        val added = item(folder)
        val photo = file("Trip/day 1/b.jpg")
        assertEquals("Something in it changed since the scan. Scan again", trash.remove(listOf(added), isPermanent = true).outcomes.single().message)
        val edited = item(folder)
        write(photo, "y".repeat(100)).toFile().setLastModified(System.currentTimeMillis() + 5000)
        assertEquals(State.NOT_MOVED, trash.remove(listOf(edited), isPermanent = true).outcomes.single().state)
        assertTrue(Files.exists(photo))
        assertEquals(State.DELETED, trash.remove(listOf(item(folder)), isPermanent = true).outcomes.single().state)
    }

    /** The bug it catches: a cache that an app began to use after the scan is taken from under it. */
    @Test fun junkThatIsInUseAgainStays() {
        val folder = file("SomeApp/cache/deep/a").parent.parent
        assertEquals("It changed a moment ago and may be in use", trash.remove(listOf(item(folder, idle = 600_000))).outcomes.single().message)
        folder.toFile().walkBottomUp().forEach { it.setLastModified(System.currentTimeMillis() - 700_000) }
        assertEquals(State.TRASHED, trash.remove(listOf(item(folder, idle = 600_000))).outcomes.single().state)
    }

    /** The bug it catches: Empty Trash deletes what Undo is putting back, because each asks for a `Trash` of its own. */
    @Test fun undoAndEmptyTakeTurns() {
        val files = List(300) { file("Many/$it.txt") }
        trash.remove(files.map(::item))
        val entries = trash.history()
        val undo = thread { Trash(Protected(listOf(storage)), journal).undo(entries) }
        while (Files.exists(entries.first().trashed)) Thread.onSpinWait()
        Trash(Protected(listOf(storage)), journal).empty()
        undo.join()
        assertEquals(300, files.count { Files.exists(it) })
        assertTrue(trash.history().all { it.state == Entry.State.RESTORED })
    }

    /** The bug it catches: a move that failed takes the next item of the same name out of History with it. */
    @Test fun aFailedMoveHidesOnlyItself() {
        val moved = file("B/cache", "two")
        trash.remove(listOf(item(moved)))
        val line = journal.toFile().readText()
        val trashed = trash.history().single().trashed
        write(journal, line.replace("/B/", "/A/") + """{"trashed":"$trashed","then":"failed"}""" + "\n" + line)
        assertEquals(moved, trash.history().single().path)
    }

    /** The bug it catches: undo replaces a file that was made since. */
    @Test fun undoNeverReplacesAnything() {
        val file = file("Download/a.zip", "old")
        trash.remove(listOf(item(file)))
        file("Download/a.zip", "new")
        assertEquals("Something else is at its original place now", trash.undo(trash.history()).single().message)
        assertEquals("new", file.toFile().readText())
        assertEquals(Entry.State.IN_TRASH, trash.history().single().state)
    }

    @Test fun theFoldersOfThePhoneNeverGo() {
        for (name in Protected.FOLDERS) Files.createDirectories(storage.resolve(name))
        for (name in Protected.FOLDERS) assertNotNull(name, trash.refusal(storage.resolve(name)))
        assertNotNull(trash.refusal(storage))
        assertNotNull(trash.refusal(storage.parent))
        assertNotNull(trash.refusal(storage.resolve("Pictures/../DCIM")))
        assertNotNull(trash.refusal(storage.resolve("../app")))
        assertNull(trash.refusal(storage.resolve("DCIM/Camera")))
        val outcomes = trash.remove(Protected.FOLDERS.map { item(storage.resolve(it)) }, isPermanent = true).outcomes
        assertTrue(outcomes.all { it.state == State.NOT_MOVED })
    }

    /** The bug it catches: `dcim` is the folder `DCIM` on Android's storage (and on this Mac's disk). */
    @Test fun anotherSpellingOfAProtectedFolderIsRefusedToo() {
        Files.createDirectories(storage.resolve("DCIM"))
        Files.createDirectories(storage.resolve("Android/media"))
        assertNotNull(trash.refusal(storage.resolve("dcim")))
        assertNotNull(trash.refusal(storage.resolve("android/MEDIA")))
        assertNotNull(trash.refusal(storage.resolve("ANDROID")))
    }

    /** The bug it catches: a link in place of a folder sends the move somewhere else. */
    @Test fun nothingBehindALinkGoes() {
        val outside = Files.createDirectory(storage.parent.resolve("outside"))
        val file = write(outside.resolve("a.txt"), "x")
        Files.createSymbolicLink(storage.resolve("link"), outside)
        assertEquals("Reached through a link", trash.refusal(storage.resolve("link/a.txt")))
        assertEquals(State.NOT_MOVED, trash.remove(listOf(TrashItem(storage.resolve("link/a.txt"), Stamp.of(file)!!, Contents.of(file)))).outcomes.single().state)
        assertTrue(Files.exists(file))
    }

    /** The bug it catches: emptying the Trash follows a link out of it. */
    @Test fun emptyingDeletesALinkAndNotWhatItPointsTo() {
        val outside = Files.createDirectory(storage.parent.resolve("outside"))
        val kept = write(outside.resolve("a.txt"), "x")
        val folder = file("Old/b.txt").parent
        Files.createSymbolicLink(folder.resolve("link"), outside)
        trash.remove(listOf(item(folder)))
        assertTrue(trash.empty())
        assertTrue(Files.exists(kept))
        assertEquals(0, trash.size())
        assertEquals(Entry.State.DELETED, trash.history().single().state)
    }

    @Test fun hardcoreModeDeletesAndSaysSo() {
        val folder = file("Old/deep/a.txt").parent.parent
        assertEquals(State.DELETED, trash.remove(listOf(item(folder)), isPermanent = true).outcomes.single().state)
        assertFalse(Files.exists(folder))
        assertEquals(0, trash.size())
        assertEquals(listOf(".nomedia"), storage.resolve(Trash.FOLDER).toFile().list()!!.toList())
        assertEquals(Entry.State.DELETED, trash.history().single().state)
        assertTrue(trash.undo(trash.history()).isEmpty())
    }

    /** The bug it catches: History says "deleted" of files that are only out of reach, or that someone took out of the Trash. */
    @Test fun historyDoesNotGuess() {
        val card = Files.createDirectory(storage.parent.resolve("card"))
        val both = Trash(Protected(listOf(storage, card)), journal)
        val photo = write(card.resolve("a.jpg"), "x")
        both.remove(listOf(item(photo), item(file("Old/b.txt"))))
        assertEquals(listOf(Entry.State.IN_TRASH, Entry.State.AWAY), trash.history().map { it.state })
        assertTrue(trash.empty())
        assertEquals(listOf(Entry.State.DELETED, Entry.State.AWAY), trash.history().map { it.state })
        val inTrash = both.history().last()
        assertEquals(Entry.State.IN_TRASH, inTrash.state)
        Files.move(inTrash.trashed, photo)
        assertEquals(Entry.State.GONE, both.history().last().state)
    }

    /** The bug it catches: Android ends the app while it empties the Trash, and Undo puts half a folder back as if it were all. */
    @Test fun halfOfAFolderIsNotOfferedAsIfItWereWhole() {
        val stuck = file("Trip/day 2/b.jpg").parent
        file("Trip/day 1/a.jpg")
        val other = file("Old/c.txt")
        trash.remove(listOf(item(stuck.parent), item(other)))
        val trashed = trash.history().first { it.path == stuck.parent }.trashed.resolve("day 2")
        assertTrue(trashed.toFile().setWritable(false))
        try { assertFalse(trash.empty()) } finally { trashed.toFile().setWritable(true) }
        assertEquals(listOf(Entry.State.DELETED, Entry.State.PARTLY_DELETED), trash.history().map { it.state })
        assertTrue(trash.undo(trash.history()).isEmpty())
        assertTrue(trash.empty())
        assertTrue(trash.history().all { it.state == Entry.State.DELETED })
    }

    /** The bug it catches: on a full phone the note that a folder is being emptied finds no room, and Undo offers half of it after all. */
    @Test fun emptyingMakesRoomForItsNotes() {
        trash.remove(listOf(item(file("Old/a.txt").parent)))
        val reserve = journal.resolveSibling("reserve")
        assertTrue(Files.exists(reserve))
        assertTrue(trash.empty())
        assertFalse(Files.exists(reserve))
        trash.history()
        assertTrue(Files.exists(reserve))
    }

    /** The bug it catches: a memory card is taken out while the Trash is emptied, and History calls what is still on it deleted. */
    @Test fun aCardTakenOutWhileEmptyingLosesNothing() {
        val card = Files.createDirectory(storage.parent.resolve("card"))
        val both = Trash(Protected(listOf(storage, card)), journal)
        val photo = write(card.resolve("a.jpg"), "x")
        val many = List(2000) { file("Many/$it.txt") }.first().parent
        both.remove(listOf(item(photo), item(many)))
        val trashed = both.history().first { it.path == many }.trashed
        val emptying = thread { both.empty() }
        while (trashed.toFile().list()!!.size == 2000) Thread.onSpinWait()
        Files.move(card, storage.parent.resolve("pocket"))
        emptying.join()
        Files.move(storage.parent.resolve("pocket"), card)
        val entry = both.history().first { it.path == photo }
        assertEquals(Entry.State.IN_TRASH, entry.state)
        assertEquals(State.TRASHED, both.undo(listOf(entry)).single().state)
    }

    @Test fun whatIsInTheTrashCantGoThereAgain() {
        val file = file("Old/a.txt")
        trash.remove(listOf(item(file)))
        assertEquals("Already in macontrol's Trash", trash.refusal(trash.history().single().trashed))
        assertNotNull(trash.refusal(storage.resolve(Trash.FOLDER)))
    }

    /** The bug it catches: a line cut off when Android ended the app makes the whole history unreadable. */
    @Test fun aTornJournalLineIsSkipped() {
        trash.remove(listOf(item(file("Old/a.txt"))))
        // Cut in the middle of a letter of two bytes.
        journal.toFile().appendBytes("{\"batch\":\"tö".toByteArray().dropLast(1).toByteArray())
        trash.remove(listOf(item(file("Old/b.txt"))))
        assertEquals(listOf("b.txt", "a.txt"), trash.history().map { it.path.fileName.toString() })
    }

    @Test fun aJournalCannotSendUndoAnywhereElse() {
        val outside = write(storage.resolve("secret.txt"), "x")
        Files.createDirectories(journal.parent)
        write(journal, """{"batch":"b","date":"2026-12-24T10:00:00Z","path":"$storage/copy.txt","trashed":"$outside","bytes":1}""" + "\n")
        assertEquals(State.NOT_MOVED, trash.undo(trash.history()).single().state)
        assertTrue(Files.exists(outside))
    }

    @Test fun aScanFindsEverythingOnceAndFollowsNoLink() {
        file("DCIM/Camera/1.jpg")
        file("DCIM/Camera/2.jpg")
        file("Download/a.zip")
        Files.createSymbolicLink(storage.resolve("loop"), storage)
        val tree = ScanTree(storage.toString(), "Phone")
        Scanner().scan(storage, tree, 0)
        tree.finish()
        assertEquals(300, tree.size(0))
        assertEquals(3, tree.fileCount(0))
        val photo = tree.find("$storage/DCIM/Camera/1.jpg")!!
        assertEquals("$storage/DCIM/Camera/1.jpg", tree.filePath(photo))
        assertEquals(Stamp.of(storage.resolve("DCIM/Camera/1.jpg")), tree.stamp(photo))
        val camera = tree.find("$storage/DCIM")!!
        assertTrue(tree.has(camera, Flag.FOLDER))
        assertEquals(Contents.of(storage.resolve("DCIM")), tree.contents(camera))
        tree.remove(photo)
        Files.delete(storage.resolve("DCIM/Camera/1.jpg"))
        assertEquals(Contents.of(storage.resolve("DCIM")), tree.contents(camera))
        assertEquals(200, tree.size(0))
        assertEquals(2, tree.fileCount(0))
    }
}

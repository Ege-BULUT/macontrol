package dev.macontrol.safety

import dev.macontrol.core.Contents
import dev.macontrol.core.Copies
import dev.macontrol.core.CopyFinder
import dev.macontrol.core.Stamp
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.file.FileAlreadyExistsException
import java.nio.file.FileVisitResult
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.Path
import java.nio.file.Paths
import java.nio.file.SimpleFileVisitor
import java.nio.file.attribute.BasicFileAttributes
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.UUID

/**
 * Something to remove, with what the scan saw there. `idle` is for junk that may be in use: how many milliseconds nothing
 * in it may have changed. `copy` is for duplicates: the file that stays, which must hold the same bytes when this one goes.
 */
class TrashItem(val path: Path, val stamp: Stamp, val contents: Contents, val reason: String? = null, val idle: Long = 0, val copy: Path? = null) {
    val bytes get() = contents.bytes
}

/** The ticked copies, each with the file of its group that stays. */
fun Copies.toRemove(ticked: Set<Int>): List<TrashItem> =
    chosen(ticked).map { (node, stays) -> TrashItem(Paths.get(tree.filePath(node)), tree.stamp(node), tree.contents(node), copy = Paths.get(tree.filePath(stays))) }

/** What happened to one item. `message` says why it was not moved. */
class Outcome(val path: Path, val bytes: Long, val state: State, val message: String? = null) {
    enum class State { TRASHED, DELETED, PARTLY_DELETED, NOT_MOVED }
}

class Report(val batch: String, val outcomes: List<Outcome>) {
    /** No longer where they were. */
    val moved get() = outcomes.filter { it.state != Outcome.State.NOT_MOVED }
    val finished get() = outcomes.filter { it.state == Outcome.State.TRASHED || it.state == Outcome.State.DELETED }
}

/** One removed item in History. */
class Entry(
    val batch: String, val date: Instant, val path: Path, val trashed: Path, val bytes: Long, val isPermanent: Boolean, val agent: String?, val reason: String?,
    /** What macontrol did with it later: "restored" or "deleted"; "kept" when a permanent deletion ended with it in the Trash, whole; "emptying" when Empty Trash began with it and did not finish. */
    private val then: String, private val isAway: Boolean,
) {
    /** AWAY: on a memory card that is not in the phone. GONE: not in the Trash, and it wasn't macontrol that deleted it. */
    enum class State { IN_TRASH, RESTORED, DELETED, PARTLY_DELETED, AWAY, GONE }

    /** Asks the storage: anyone can take a file out of the Trash, and Android can end the app at any moment. */
    val state: State
        get() = when {
            then == "restored" -> State.RESTORED
            then == "deleted" -> State.DELETED
            isAway -> State.AWAY
            !Files.exists(trashed, NOFOLLOW_LINKS) -> State.GONE
            else -> if (isPermanent && then != "kept" || then == "emptying") State.PARTLY_DELETED else State.IN_TRASH
        }

    /** The state when History was read, for the screen: asking for thousands of files while drawing would hold it up. */
    val shown: State by lazy { state }
}

/**
 * The only code in the Android app that moves or deletes a file (`SinkTest` checks that).
 *
 * Android has no Trash that apps share, so macontrol keeps its own: a folder on the same storage, which a move reaches in
 * one step whatever the size. It is a plain folder with a plain name, so its files can be found with any file manager,
 * and they stay when macontrol is uninstalled.
 */
class Trash(val protected: Protected, private val journal: Path, private val now: () -> Instant = Instant::now) {
    /** On a full phone nothing could go: the journal and the Trash's folder need room first. This file gives it to them. */
    private val reserve = journal.resolveSibling("reserve")

    fun refusal(path: Path) = protected.refusal(path)

    /**
     * Checks and moves each item on its own; one that can't go doesn't stop the others. `isPermanent` (hardcore mode) takes
     * the same way and then deletes from the Trash, so an interrupted delete never leaves half a folder in its place.
     * `onProgress` hears how many are done. Once `isStopped`, the rest stays where it is.
     */
    fun remove(items: List<TrashItem>, isPermanent: Boolean = false, agent: String? = null, isStopped: () -> Boolean = { false }, onProgress: (Int) -> Unit = {}): Report = synchronized(LOCK) {
        val batch = UUID.randomUUID().toString()
        val folders = HashMap<Path, Path>()
        Files.deleteIfExists(reserve)
        Report(batch, items.mapIndexed { index, item ->
            onProgress(index)
            try {
                remove(item, batch, folders, isPermanent, agent, isStopped)
            } catch (error: IOException) {
                Outcome(item.path, item.bytes, Outcome.State.NOT_MOVED, words(error))
            }
        }).also {
            // Only an empty folder can be deleted this way: one that nothing went to, or whose items are deleted already.
            for (folder in folders.values) folder.toFile().delete()
            keepReserve()
        }
    }

    private fun remove(item: TrashItem, batch: String, folders: HashMap<Path, Path>, isPermanent: Boolean, agent: String?, isStopped: () -> Boolean): Outcome {
        fun refused(reason: String) = Outcome(item.path, item.bytes, Outcome.State.NOT_MOVED, reason)
        if (isStopped()) return refused(STOPPED)
        val there = Stamp.of(item.path) ?: return refused("Already gone")
        protected.refusal(item.path)?.let { return refused(it) }
        if (!item.stamp.matches(there)) return refused("It changed since the scan. Scan again")
        if (isPermanent || item.idle > 0) {
            val contents = Contents.of(item.path)
            // In the Trash a file that came in after the scan can be put back. Deleted, it is gone without anyone having seen it.
            if (isPermanent && contents != item.contents) return refused("Something in it changed since the scan. Scan again")
            if (now().toEpochMilli() - maxOf(contents.newest, there.changed) in 0 until item.idle) return refused("It changed a moment ago and may be in use")
        }
        // A copy in the Trash is no copy: it goes with the next emptying.
        val stays = item.copy?.let(Stamp::of)
        if (item.copy != null && (protected.refusal(item.copy) != null || !CopyFinder.areCopies(item.path, item.copy, isStopped)))
            return refused(if (isStopped()) STOPPED else "${item.copy.fileName}, which was to stay, could not be read or is no longer an exact copy of it. Scan again")
        val volume = protected.volumes.first { item.path.startsWith(it) }
        val target = free(folders.getOrPut(volume) { batchFolder(volume) }, item.path.fileName.toString())
        val line = JSONObject()
            .put("batch", batch).put("date", now().toString()).put("path", item.path.toString()).put("trashed", target.toString()).put("bytes", item.bytes)
        if (isPermanent) line.put("permanent", true)
        if (agent != null) line.put("agent", agent)
        if (item.reason != null) line.put("reason", item.reason)
        // Written first: if Android ends the app right after the move, History still knows where the item is.
        append(line)
        try {
            Files.move(item.path, target)
        } catch (error: IOException) {
            note(target, "failed")
            return refused(words(error))
        }
        if (!isPermanent && item.copy == null) return Outcome(item.path, item.bytes, Outcome.State.TRASHED)
        // Any app may have written to it, or taken the copy that was to stay, until the move. From here on none finds it
        // under its name, so this look is the last one, and nothing is deleted that it did not see. A copy gets it on its way
        // to the Trash too: whoever empties that trusts that the other one is still there.
        if (Contents.of(target) != item.contents || stays != item.copy?.let(Stamp::of)) {
            return try {
                Files.move(target, item.path)
                note(target, "failed")
                refused("Something changed at the last moment. Scan again")
            } catch (_: IOException) {
                // Something else is at its place already. It is whole, and holds what nobody agreed to lose.
                note(target, "kept")
                Outcome(item.path, item.bytes, Outcome.State.PARTLY_DELETED, "Something changed at the last moment. It is in the Trash, and History can put it back")
            }
        }
        if (!isPermanent) return Outcome(item.path, item.bytes, Outcome.State.TRASHED)
        val isGone = delete(target)
        if (isGone) note(target, "deleted")
        return Outcome(item.path, item.bytes, if (isGone) Outcome.State.DELETED else Outcome.State.PARTLY_DELETED, if (isGone) null else "Partly deleted. The rest is in the Trash; empty the Trash to finish")
    }

    /** Puts a batch back, or some of it. Nothing is replaced: an item whose place was taken stays in the Trash. */
    fun undo(entries: List<Entry>): List<Outcome> = synchronized(LOCK) { entries.filter { it.state == Entry.State.IN_TRASH }.map(::undo) }

    private fun undo(entry: Entry): Outcome {
        fun failed(reason: String) = Outcome(entry.path, entry.bytes, Outcome.State.NOT_MOVED, reason)
        if (protected.volumes.none { entry.trashed.startsWith(it.resolve(FOLDER)) }) return failed("It is not in macontrol's Trash")
        if (protected.refusal(entry.path) != null) return failed("The folder it came from no longer exists")
        return try {
            // ponytail: Android offers apps no rename that refuses to replace, so this looks first. A file made in the same
            // instant would be lost; native code could close that gap with RENAME_NOREPLACE.
            Files.move(entry.trashed, entry.path)
            note(entry.trashed, "restored")
            entry.trashed.parent.toFile().delete()
            Outcome(entry.path, entry.bytes, Outcome.State.TRASHED)
        } catch (_: FileAlreadyExistsException) {
            failed("Something else is at its original place now")
        } catch (error: IOException) {
            failed(words(error))
        }
    }

    /** What the Trash takes up, on every storage. */
    fun size(): Long = protected.volumes.sumOf { volume ->
        var bytes = 0L
        val trash = volume.resolve(FOLDER)
        // Android writes a few bytes into the marker file, which stays there while the Trash is empty.
        walk(trash) { if (it != trash.resolve(".nomedia")) bytes += Stamp.of(it)?.size ?: 0 }
        bytes
    }

    /** Deletes everything in the Trash for good. False when something could not be deleted. */
    fun empty(): Boolean = synchronized(LOCK) {
        val waiting = history().filter { it.state == Entry.State.IN_TRASH || it.state == Entry.State.PARTLY_DELETED }
        val folders = waiting.mapTo(HashSet()) { it.trashed }
        // On a full phone the first note would find no room. `history` makes it again.
        Files.deleteIfExists(reserve)
        // Said before the first file in it goes: if Android ends the app now, Undo must not put half a folder back as if it were all.
        val isEmpty = protected.volumes.map { volume ->
            !Files.exists(volume.resolve(FOLDER), NOFOLLOW_LINKS) || delete(volume.resolve(FOLDER)) { if (it in folders) note(it, "emptying") }
        }.all { it }
        // Not what went away with a memory card that was just taken out.
        for (entry in waiting) if (entry.state == Entry.State.GONE && protected.volumes.any { entry.trashed.startsWith(it) && Files.exists(it) }) note(entry.trashed, "deleted")
        isEmpty
    }

    /** Every removed item, newest first. A line cut off by a crash is skipped. */
    fun history(): List<Entry> = synchronized(LOCK) {
        keepReserve()
        if (!Files.exists(journal)) return@synchronized emptyList()
        val lines = ArrayList<JSONObject>()
        // In order: a name that became free again is used by the next item.
        val last = HashMap<String, JSONObject>()
        // Not `readAllLines`, which throws at a letter that was cut in half.
        for (text in journal.toFile().readText().lines()) {
            val line = try { JSONObject(text) } catch (_: JSONException) { continue }
            val trashed = line.optString("trashed")
            if (line.has("then")) last[trashed]?.put("then", line.optString("then")) else { lines.add(line); last[trashed] = line }
        }
        lines.filter { it.optString("then") != "failed" }.mapNotNull {
            try {
                val trashed = Paths.get(it.getString("trashed"))
                Entry(
                    it.getString("batch"), Instant.parse(it.getString("date")), Paths.get(it.getString("path")), trashed, it.getLong("bytes"),
                    it.optBoolean("permanent"), it.optString("agent").ifEmpty { null }, it.optString("reason").ifEmpty { null }, it.optString("then"),
                    isAway = protected.volumes.none { volume -> trashed.startsWith(volume) },
                )
            } catch (_: Exception) {
                null
            }
        }.reversed()
    }

    /** What became of an item in the Trash. It happened already, so a journal that can't be written changes nothing about it. */
    private fun note(trashed: Path, then: String) = try { append(JSONObject().put("trashed", trashed.toString()).put("then", then)) } catch (_: IOException) {}

    private fun keepReserve() {
        if (reserve.toFile().length() >= RESERVE) return
        try {
            Files.createDirectories(reserve.parent)
            reserve.toFile().writeBytes(ByteArray(RESERVE))
        } catch (_: IOException) {
            // Full already. The next time there may be room.
        }
    }

    private fun append(line: JSONObject) {
        Files.createDirectories(journal.parent)
        RandomAccessFile(journal.toFile(), "rw").use {
            val end = it.length()
            if (end > 0) it.seek(end - 1)
            val isTorn = end > 0 && it.read() != '\n'.code
            it.seek(end)
            it.write(((if (isTorn) "\n" else "") + line + "\n").toByteArray())
            it.fd.sync()
        }
    }

    /** A new folder in the Trash, named after the time so that people find things in it without macontrol. */
    private fun batchFolder(volume: Path): Path {
        val trash = volume.resolve(FOLDER)
        if (Files.isSymbolicLink(trash)) throw IOException("macontrol's Trash was replaced by a link")
        Files.createDirectories(trash)
        // Keeps the pictures in it out of the gallery.
        trash.resolve(".nomedia").let { if (!Files.exists(it, NOFOLLOW_LINKS)) Files.createFile(it) }
        val name = DateTimeFormatter.ofPattern("yyyy-MM-dd HH.mm.ss").withZone(ZoneId.systemDefault()).format(now())
        return Files.createDirectory(free(trash, name))
    }

    private fun free(folder: Path, name: String): Path {
        var path = folder.resolve(name)
        var number = 2
        while (Files.exists(path, NOFOLLOW_LINKS)) path = folder.resolve("${number++} $name")
        return path
    }

    /** Only ever called on something in the Trash. Links are deleted, never followed. True when nothing of it is left. */
    private fun delete(path: Path, onFolder: (Path) -> Unit = {}): Boolean {
        check(protected.volumes.any { path.startsWith(it.resolve(FOLDER)) })
        walk(path, onFolder) { try { Files.delete(it) } catch (_: IOException) {} }
        // Asks the storage: on a full phone Android reports errors for files it did delete, and on a memory card that was just
        // taken out everything seems to be gone.
        return !Files.exists(path, NOFOLLOW_LINKS) && protected.volumes.any { path.startsWith(it) && Files.exists(it) }
    }

    /** Files before the folders they are in; `onFolder` hears of a folder before all that. What can't be read is left out. */
    private fun walk(path: Path, onFolder: (Path) -> Unit = {}, visit: (Path) -> Unit) {
        Files.walkFileTree(path, object : SimpleFileVisitor<Path>() {
            override fun preVisitDirectory(folder: Path, attributes: BasicFileAttributes) = FileVisitResult.CONTINUE.also { onFolder(folder) }
            override fun visitFile(file: Path, attributes: BasicFileAttributes) = FileVisitResult.CONTINUE.also { visit(file) }
            override fun visitFileFailed(file: Path, error: IOException) = FileVisitResult.CONTINUE
            override fun postVisitDirectory(folder: Path, error: IOException?) = FileVisitResult.CONTINUE.also { visit(folder) }
        })
    }

    private fun words(error: IOException): String = when (error) {
        is java.nio.file.NoSuchFileException -> "Already gone"
        is java.nio.file.AccessDeniedException -> "Android does not let macontrol move it"
        else -> {
            val reason = (error as? java.nio.file.FileSystemException)?.reason ?: error.message ?: "It could not be moved"
            if ("No space left" in reason) "The phone is completely full. Delete one file in another app first, then try again" else reason
        }
    }

    companion object {
        private const val STOPPED = "You stopped it"
        const val FOLDER = CopyFinder.TRASH_FOLDER
        /** One for every `Trash`: each has the volumes of its moment, but they share the folder and the journal. */
        private val LOCK = Any()
        private const val RESERVE = 1024 * 1024
    }
}

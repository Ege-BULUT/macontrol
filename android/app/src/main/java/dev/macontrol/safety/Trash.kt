package dev.macontrol.safety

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

/** Something to remove, with what the scan saw there. */
class TrashItem(val path: Path, val stamp: Stamp, val bytes: Long, val reason: String? = null)

/** What happened to one item. `message` says why it was not moved. */
class Outcome(val path: Path, val bytes: Long, val state: State, val message: String? = null) {
    enum class State { TRASHED, DELETED, PARTLY_DELETED, NOT_MOVED }
}

class Report(val batch: String, val outcomes: List<Outcome>) {
    val moved get() = outcomes.filter { it.state != Outcome.State.NOT_MOVED }
}

/** One removed item in History. */
class Entry(
    val batch: String, val date: Instant, val path: Path, val trashed: Path, val bytes: Long, val isPermanent: Boolean, val agent: String?, val reason: String?,
    val isRestored: Boolean,
) {
    enum class State { IN_TRASH, RESTORED, DELETED, PARTLY_DELETED }

    /** Asks the storage: the Trash can be emptied by hand, and the app can be killed at any moment. */
    val state: State
        get() {
            if (isRestored) return State.RESTORED
            val isThere = Files.exists(trashed, NOFOLLOW_LINKS)
            return if (isPermanent) (if (isThere) State.PARTLY_DELETED else State.DELETED) else if (isThere) State.IN_TRASH else State.DELETED
        }
}

/**
 * The only code in the Android app that moves or deletes a file (`SinkTest` checks that).
 *
 * Android has no Trash that apps share, so macontrol keeps its own: a folder on the same storage, which a move reaches in
 * one step whatever the size. It is a plain folder with a plain name, so its files can be found with any file manager,
 * and they stay when macontrol is uninstalled.
 */
class Trash(val protected: Protected, private val journal: Path, private val now: () -> Instant = Instant::now) {
    fun refusal(path: Path) = protected.refusal(path)

    /**
     * Checks and moves each item on its own; one that can't go doesn't stop the others. `isPermanent` (hardcore mode) takes
     * the same way and then deletes from the Trash, so an interrupted delete never leaves half a folder in its place.
     */
    @Synchronized
    fun remove(items: List<TrashItem>, isPermanent: Boolean = false, agent: String? = null): Report {
        val batch = UUID.randomUUID().toString()
        val folders = HashMap<Path, Path>()
        return Report(batch, items.map { item ->
            try {
                remove(item, batch, folders, isPermanent, agent)
            } catch (error: IOException) {
                Outcome(item.path, item.bytes, Outcome.State.NOT_MOVED, words(error))
            }
        }).also {
            // Only an empty folder can be deleted this way: one that nothing went to, or whose items are deleted already.
            for (folder in folders.values) folder.toFile().delete()
        }
    }

    private fun remove(item: TrashItem, batch: String, folders: HashMap<Path, Path>, isPermanent: Boolean, agent: String?): Outcome {
        fun refused(reason: String) = Outcome(item.path, item.bytes, Outcome.State.NOT_MOVED, reason)
        val there = Stamp.of(item.path) ?: return refused("Already gone")
        protected.refusal(item.path)?.let { return refused(it) }
        if (!item.stamp.matches(there)) return refused("It changed since the scan. Scan again")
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
            append(JSONObject().put("batch", batch).put("trashed", target.toString()).put("undone", "failed"))
            return refused(words(error))
        }
        if (!isPermanent) return Outcome(item.path, item.bytes, Outcome.State.TRASHED)
        val isGone = delete(target)
        return Outcome(item.path, item.bytes, if (isGone) Outcome.State.DELETED else Outcome.State.PARTLY_DELETED, if (isGone) null else "The rest is in the Trash")
    }

    /** Puts a batch back, or some of it. Nothing is replaced: an item whose place was taken stays in the Trash. */
    @Synchronized
    fun undo(entries: List<Entry>): List<Outcome> = entries.filter { it.state == Entry.State.IN_TRASH }.map { entry ->
        fun failed(reason: String) = Outcome(entry.path, entry.bytes, Outcome.State.NOT_MOVED, reason)
        if (protected.volumes.none { entry.trashed.startsWith(it.resolve(FOLDER)) }) return@map failed("It is not in macontrol's Trash")
        if (protected.refusal(entry.path) != null) return@map failed("The folder it came from no longer exists")
        try {
            // ponytail: Android offers apps no rename that refuses to replace, so this looks first. A file made in the same
            // instant would be lost; native code could close that gap with RENAME_NOREPLACE.
            Files.move(entry.trashed, entry.path)
            append(JSONObject().put("batch", entry.batch).put("trashed", entry.trashed.toString()).put("undone", "restored"))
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
        walk(volume.resolve(FOLDER)) { path, _ -> bytes += Stamp.of(path)?.size ?: 0; true }
        bytes
    }

    /** Deletes everything in the Trash for good. False when something could not be deleted. */
    @Synchronized
    fun empty(): Boolean = protected.volumes.map { volume -> !Files.exists(volume.resolve(FOLDER), NOFOLLOW_LINKS) || delete(volume.resolve(FOLDER)) }.all { it }

    /** Every removed item, newest first. A line cut off by a crash is skipped. */
    @Synchronized
    fun history(): List<Entry> {
        if (!Files.exists(journal)) return emptyList()
        val lines = Files.readAllLines(journal).mapNotNull { try { JSONObject(it) } catch (_: JSONException) { null } }
        val undone = lines.filter { it.has("undone") }.associate { it.getString("trashed") to it.getString("undone") }
        return lines.filter { !it.has("undone") && undone[it.optString("trashed")] != "failed" }.mapNotNull {
            try {
                Entry(
                    it.getString("batch"), Instant.parse(it.getString("date")), Paths.get(it.getString("path")), Paths.get(it.getString("trashed")), it.getLong("bytes"),
                    it.optBoolean("permanent"), it.optString("agent").ifEmpty { null }, it.optString("reason").ifEmpty { null }, undone[it.getString("trashed")] == "restored",
                )
            } catch (_: Exception) {
                null
            }
        }.reversed()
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

    /** Only ever called on something in the Trash. Links are deleted, never followed. */
    private fun delete(path: Path): Boolean {
        check(protected.volumes.any { path.startsWith(it.resolve(FOLDER)) })
        return walk(path) { item, _ -> try { Files.delete(item); true } catch (_: IOException) { false } }
    }

    /** Files before the folders they are in. False when `visit` was false for any of them or something can't be read. */
    private fun walk(path: Path, visit: (Path, Boolean) -> Boolean): Boolean {
        if (!Files.exists(path, NOFOLLOW_LINKS)) return true
        var isComplete = true
        Files.walkFileTree(path, object : SimpleFileVisitor<Path>() {
            override fun visitFile(file: Path, attributes: BasicFileAttributes) = step(file, false)
            override fun visitFileFailed(file: Path, error: IOException): FileVisitResult { isComplete = false; return FileVisitResult.CONTINUE }
            override fun postVisitDirectory(folder: Path, error: IOException?) = step(folder, true)
            private fun step(item: Path, isFolder: Boolean): FileVisitResult {
                if (!visit(item, isFolder)) isComplete = false
                return FileVisitResult.CONTINUE
            }
        })
        return isComplete
    }

    private fun words(error: IOException): String = when (error) {
        is java.nio.file.NoSuchFileException -> "Already gone"
        is java.nio.file.AccessDeniedException -> "Android does not let macontrol move it"
        else -> error.message ?: "It could not be moved"
    }

    companion object {
        const val FOLDER = "macontrol Trash"
    }
}

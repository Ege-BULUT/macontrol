package dev.macontrol.core

import java.io.IOException
import java.io.InputStream
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.Path
import java.nio.file.Paths
import java.security.MessageDigest
import java.util.concurrent.CancellationException

/** Files that hold the same bytes, by their nodes in the scan. The first is the one macontrol suggests keeping. */
class CopyGroup(val files: List<Int>, val size: Long)

class Copies(val groups: List<CopyGroup>, /** Files of a size that others have too, which could not be read. */ val unread: Int) {
    /** What the copies hold when one of each stays. */
    val extra get() = groups.sumOf { it.size * (it.files.size - 1) }

    /** Everything but the suggested file of each group. */
    val suggested get() = groups.flatMapTo(HashSet()) { it.files.drop(1) }

    /** What goes, each with the copy that stays. A group that would lose every file gives nothing. */
    fun chosen(ticked: Set<Int>): List<Pair<Int, Int>> = groups.flatMap { group ->
        val stays = group.files.firstOrNull { it !in ticked }
        if (stays == null) emptyList() else group.files.filter { it in ticked }.map { it to stays }
    }

    fun without(isGone: (Int) -> Boolean) = Copies(groups.map { CopyGroup(it.files.filterNot(isGone), it.size) }.filter { it.files.size > 1 }, unread)
}

/**
 * Finds files that hold the same bytes: same size, then the same start and end, then a hash of everything. The hash only
 * sorts files into groups. What proves a copy is `areCopies`, right before one is moved (`TrashItem.copy`).
 */
class CopyFinder(private val tree: ScanTree, private val isCancelled: () -> Boolean = { false }) {
    // ponytail: one file after another. Reading several at once would help on fast storage with many large copies.
    fun find(smallest: Long = SMALLEST, onProgress: (done: Long, of: Long) -> Unit = { _, _ -> }): Copies {
        val sizes = candidates(smallest).groupBy(tree::size).filterValues { it.size > 1 }
        val total = sizes.entries.sumOf { it.key * it.value.size }
        var done = 0L
        var unread = 0
        val groups = ArrayList<CopyGroup>()
        for ((size, nodes) in sizes.entries.sortedByDescending { it.key * it.value.size }) {
            fun sorted(nodes: List<Int>, isWhole: Boolean) = nodes.groupBy { node ->
                if (isCancelled()) throw CancellationException()
                try { hash(Paths.get(tree.filePath(node)), size, isWhole) } catch (_: IOException) { null.also { unread++ } }
            }.filter { it.key != null && it.value.size > 1 }.values
            val alike = sorted(nodes, isWhole = false)
            // Files that fit into their two ends were read completely.
            val same = if (size <= 2 * END) alike else alike.flatMap { sorted(it, isWhole = true) }
            groups += same.map { files -> CopyGroup(files.sortedWith(better), size) }
            done += size * nodes.size
            onProgress(done, total)
        }
        return Copies(groups.sortedByDescending { it.size * (it.files.size - 1) }, unread)
    }

    /** Not what is hidden, what apps keep for themselves, or what is in the Trash already. */
    private fun candidates(smallest: Long): List<Int> {
        val found = ArrayList<Int>()
        val open = ArrayList(listOf(0))
        while (open.isNotEmpty()) {
            val folder = open.removeAt(open.lastIndex)
            for (child in tree.children(folder)) {
                val name = tree.name(child)
                if (name.startsWith('.') || tree.has(child, Flag.REPORTED)) continue
                if (!tree.has(child, Flag.FOLDER)) { if (tree.size(child) >= smallest) found.add(child) }
                else if (!(folder == 0 && name == TRASH_FOLDER) && name.lowercase() !in APPS_OWN) open.add(child)
            }
        }
        return found
    }

    /** A file in the gallery or in Documents beats one in Download or in an app's folder, a plain name beats "photo (1)", then the older one. */
    private val better = compareBy<Int>({ if (tree.name(tree.path(it)[1]).lowercase() in FILED) 0 else 1 }, { if (NAMED_AS_COPY in tree.name(it).lowercase().substringBeforeLast('.')) 1 else 0 }, tree::changed, tree::filePath)

    private fun hash(path: Path, size: Long, isWhole: Boolean): String = open(path).use { stream ->
        val digest = MessageDigest.getInstance("SHA-256")
        val buffer = ByteArray(if (isWhole) STEP else END)
        if (isWhole || size <= 2 * END) {
            var left = size
            while (left > 0) {
                if (isCancelled()) throw CancellationException()
                val count = stream.fill(buffer)
                if (count == 0) throw IOException("It became shorter")
                digest.update(buffer, 0, count)
                left -= count
            }
        } else {
            digest.update(buffer, 0, stream.fill(buffer))
            Files.newByteChannel(path, java.nio.file.StandardOpenOption.READ, NOFOLLOW_LINKS).use {
                it.position(size - END)
                val end = java.nio.ByteBuffer.allocate(END)
                while (end.hasRemaining() && it.read(end) >= 0) Unit
                digest.update(end.array(), 0, end.position())
            }
        }
        digest.digest().joinToString("") { "%02x".format(it) }
    }

    companion object {
        /** Small files are many and free little. */
        const val SMALLEST = 100_000L
        const val TRASH_FOLDER = "macontrol Trash"
        private const val END = 1 shl 16
        internal const val STEP = 1 shl 20
        /** Folders whose files an app looks for by name, such as WhatsApp's backups. */
        private val APPS_OWN = setOf("databases", "cache", "caches", "tempcache", "imagecache", "image_cache")
        private val FILED = setOf("dcim", "pictures", "movies", "music", "documents", "recordings", "audiobooks", "podcasts")
        private val NAMED_AS_COPY = Regex("""[ _-](copy|kopya)|\(\d+\)$|~\d+$""")

        internal fun open(path: Path): InputStream = Files.newInputStream(path, java.nio.file.StandardOpenOption.READ, NOFOLLOW_LINKS)

        /** As much as there is, up to the whole buffer: one `read` may return less. */
        internal fun InputStream.fill(buffer: ByteArray): Int {
            var filled = 0
            while (filled < buffer.size) {
                val count = read(buffer, filled, buffer.size - filled)
                if (count < 0) break
                filled += count
            }
            return filled
        }

        /** Whether these are two files, not two names of one, that hold exactly the same bytes right now. False when either can't be read. */
        fun areCopies(a: Path, b: Path): Boolean = try {
            val (first, second) = Stamp.of(a) to Stamp.of(b)
            if (first == null || second == null || first.isFolder || second.isFolder || first.size != second.size || Files.isSameFile(a, b)) false
            else open(a).use { one ->
                open(b).use { two ->
                    val (left, right) = ByteArray(STEP) to ByteArray(STEP)
                    var isSame = true
                    var total = 0L
                    while (isSame) {
                        val count = one.fill(left)
                        isSame = two.fill(right) == count && left.contentEquals(right, count)
                        total += count
                        if (count < STEP) break
                    }
                    isSame && total == first.size
                }
            }
        } catch (_: IOException) {
            false
        }

        private fun ByteArray.contentEquals(other: ByteArray, count: Int): Boolean {
            for (index in 0 until count) if (this[index] != other[index]) return false
            return true
        }
    }
}

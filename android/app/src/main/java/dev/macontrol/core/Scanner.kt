package dev.macontrol.core

import java.io.IOException
import java.nio.file.DirectoryIteratorException
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.Path
import java.util.concurrent.Callable
import java.util.concurrent.CancellationException
import java.util.concurrent.ExecutorCompletionService
import java.util.concurrent.Executors

/** Reads names, sizes and dates below a folder. Never opens a file and never follows a link. */
class Scanner(private val threads: Int = 6) {
    private class Entry(val name: String, val stamp: Stamp)
    /** `entries` is null for a folder that can't be read. */
    private class Listing(val node: Int, val path: Path, val entries: List<Entry>?)

    /**
     * Adds everything below `folder` to `tree` under `node`. Folders are read side by side, since each one waits for the
     * storage; the tree itself is built by the caller's thread only.
     */
    fun scan(folder: Path, tree: ScanTree, node: Int, skip: (Path) -> Boolean = { false }, isCancelled: () -> Boolean = { false }, onProgress: (files: Int, bytes: Long) -> Unit = { _, _ -> }) {
        val pool = Executors.newFixedThreadPool(threads)
        try {
            val done = ExecutorCompletionService<Listing>(pool)
            var open = 1
            var files = 0
            var bytes = 0L
            done.submit { list(node, folder) }
            while (open > 0) {
                if (isCancelled()) throw CancellationException()
                val listing = done.take().get()
                open--
                if (listing.entries == null) { tree.mark(listing.node, Flag.UNREADABLE); continue }
                for (entry in listing.entries) {
                    val stamp = entry.stamp
                    val child = tree.add(listing.node, entry.name, stamp.size, if (stamp.isFolder) Flag.FOLDER else 0, stamp.inode, stamp.changed)
                    if (stamp.isFolder) {
                        val path = listing.path.resolve(entry.name)
                        if (skip(path)) continue
                        open++
                        done.submit { list(child, path) }
                    } else {
                        files++
                        bytes += stamp.size
                    }
                }
                onProgress(files, bytes)
            }
        } finally {
            pool.shutdownNow()
        }
    }

    private fun list(node: Int, folder: Path): Listing = try {
        val entries = ArrayList<Entry>()
        Files.newDirectoryStream(folder).use { stream -> for (path in stream) Stamp.of(path)?.let { entries.add(Entry(path.fileName.toString(), it)) } }
        // The order a folder is read in is not the same every time.
        entries.sortBy { it.name }
        Listing(node, folder, entries)
    } catch (_: IOException) {
        Listing(node, folder, null)
    } catch (_: DirectoryIteratorException) {
        Listing(node, folder, null)
    }
}

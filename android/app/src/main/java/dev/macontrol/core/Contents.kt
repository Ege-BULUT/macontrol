package dev.macontrol.core

import java.io.IOException
import java.nio.file.FileVisitResult
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.SimpleFileVisitor
import java.nio.file.attribute.BasicFileAttributes

/**
 * The files in a folder, added up. A folder's own date says nothing about what is deeper in it, so this is how to tell
 * whether it still holds what the scan saw. `newest` is the date of the file that changed last, 0 without files.
 */
data class Contents(val files: Int, val bytes: Long, val newest: Long) {
    companion object {
        /** Looks at the storage now. Counts what `Scanner` counts: no links, and nothing it can't read. */
        fun of(path: Path): Contents {
            var files = 0
            var bytes = 0L
            var newest = 0L
            Files.walkFileTree(path, object : SimpleFileVisitor<Path>() {
                override fun visitFile(file: Path, attributes: BasicFileAttributes): FileVisitResult {
                    if (attributes.isRegularFile) { files++; bytes += attributes.size(); newest = maxOf(newest, attributes.lastModifiedTime().toMillis()) }
                    return FileVisitResult.CONTINUE
                }
                override fun visitFileFailed(file: Path, error: IOException) = FileVisitResult.CONTINUE
                override fun postVisitDirectory(folder: Path, error: IOException?) = FileVisitResult.CONTINUE
            })
            return Contents(files, bytes, newest)
        }
    }
}

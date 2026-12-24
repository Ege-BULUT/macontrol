package dev.macontrol.core

import java.io.IOException
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.Path
import java.nio.file.attribute.FileTime

/** Tells whether what is at a path is still what the scan saw there. `size` is 0 for a folder. */
data class Stamp(val isFolder: Boolean, val inode: Long, val changed: Long, val size: Long) {
    /**
     * A file must not have changed at all. A folder's own date changes with every file added to it, so its number is
     * enough; memory cards invent those numbers anew after a while, so there an unchanged date is enough.
     */
    fun matches(now: Stamp) = isFolder == now.isFolder &&
        if (isFolder) inode == now.inode || changed == now.changed else size == now.size && changed == now.changed

    companion object {
        /** Null when there is nothing, or something that is neither a file nor a folder, such as a link. */
        fun of(path: Path): Stamp? = try {
            of(Files.readAttributes(path, "unix:isDirectory,isRegularFile,ino,lastModifiedTime,size", NOFOLLOW_LINKS))
        } catch (_: IOException) {
            null
        }

        fun of(attributes: Map<String, Any?>): Stamp? {
            val isFolder = attributes["isDirectory"] as Boolean
            if (!isFolder && attributes["isRegularFile"] != true) return null
            return Stamp(isFolder, attributes["ino"] as Long, (attributes["lastModifiedTime"] as FileTime).toMillis(), if (isFolder) 0 else attributes["size"] as Long)
        }
    }
}

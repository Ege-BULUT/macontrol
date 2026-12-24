package dev.macontrol.safety

import java.io.IOException
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.Path

/** What macontrol never moves, whoever asks and whatever mode it is in. */
class Protected(val volumes: List<Path>) {
    /** Why nothing may move `path`; null when it may. */
    fun refusal(path: Path): String? {
        if (!path.isAbsolute || path.normalize() != path) return "Not a plain path"
        val volume = volumes.firstOrNull { path.startsWith(it) && path != it } ?: return "Outside your files"
        // A link on the way could lead anywhere.
        try {
            if (path.parent.toRealPath() != volume.toRealPath().resolve(volume.relativize(path)).parent) return "Reached through a link"
        } catch (_: IOException) {
            return "Already gone"
        }
        var at = path
        while (at != volume) {
            if (isSame(at, volume.resolve(Trash.FOLDER))) return "Already in macontrol's Trash"
            at = at.parent
        }
        val name = FOLDERS.firstOrNull { isSame(path, volume.resolve(it)) } ?: return null
        return if (name.startsWith("Android")) "Android needs the $name folder" else "macontrol never removes your $name folder"
    }

    /**
     * Android's storage ignores case and even invisible letters, so one folder answers to many names. The file system
     * knows best; names are compared only when it doesn't answer.
     */
    private fun isSame(path: Path, folder: Path): Boolean = path == folder || try {
        Files.exists(folder, NOFOLLOW_LINKS) && Files.isSameFile(path, folder)
    } catch (_: IOException) {
        path.toString().equals(folder.toString(), ignoreCase = true)
    }

    companion object {
        /** The folders Android makes on every storage (`Environment.STANDARD_DIRECTORIES`), and the ones apps live in. */
        val FOLDERS = listOf(
            "Alarms", "Audiobooks", "DCIM", "Documents", "Download", "Movies", "Music", "Notifications", "Pictures", "Podcasts", "Recordings", "Ringtones",
            "Android", "Android/data", "Android/media", "Android/obb",
        )
    }
}

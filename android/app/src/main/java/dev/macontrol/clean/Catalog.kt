package dev.macontrol.clean

import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import dev.macontrol.safety.Trash
import java.util.concurrent.TimeUnit

/** SAFE comes back by itself, REVIEW is worth a look first, MANUAL is only shown: macontrol does not remove it from Clean. */
enum class Safety(val title: String) { SAFE("Safe"), REVIEW("Review"), MANUAL("Manual") }

enum class Category(val title: String) { CACHES("App caches"), MESSAGES("Messaging apps"), DOWNLOADS("Downloads"), LEFTOVERS("Logs and leftovers") }

/** One kind of junk. `note` says what is gone without it. */
enum class Rule(val id: String, val title: String, val category: Category, val safety: Safety, val note: String) {
    THUMBNAILS("thumbnails", "Thumbnails", Category.CACHES, Safety.SAFE, "Small previews of your photos and videos. Android makes them again when they are needed."),
    CACHE_FOLDERS("cache-folders", "App cache folder", Category.CACHES, Safety.SAFE, "Temporary files an app keeps in your storage. The app makes them again."),
    OTHER_CACHES("other-caches", "Folder named cache", Category.CACHES, Safety.REVIEW, "Most are temporary files that an app makes again. But the folder around it can be your own, as in a backup, so look first."),
    STATUSES("whatsapp-statuses", "WhatsApp statuses", Category.MESSAGES, Safety.SAFE, "Statuses you looked at. WhatsApp shows them for a day and then deletes them itself."),
    SENT("whatsapp-sent", "Sent in WhatsApp", Category.MESSAGES, Safety.REVIEW, "WhatsApp's own copies of what you sent. Your originals stay; in the chat the files no longer open."),
    BACKUPS("whatsapp-backups", "Older WhatsApp backups", Category.MESSAGES, Safety.REVIEW, "Backups of earlier days. The newest one, msgstore.db, stays."),
    TELEGRAM("telegram-media", "Telegram media", Category.MESSAGES, Safety.REVIEW, "Files Telegram saved here. It can download them again as long as they are in the chat."),
    RECEIVED("whatsapp-media", "Received in WhatsApp", Category.MESSAGES, Safety.MANUAL, "Photos and files from your chats. WhatsApp keeps no copy, so choose what goes: WhatsApp > Settings > Storage and data > Manage storage."),
    INSTALLERS("installers", "App installer", Category.DOWNLOADS, Safety.REVIEW, "Apps installed from it keep working. You need it only to install the app again."),
    UNFINISHED("unfinished-downloads", "Unfinished download", Category.DOWNLOADS, Safety.REVIEW, "A download that stopped. It can't be opened; download the file again if you need it."),
    GALLERY_TRASH("gallery-trash", "Deleted in the gallery", Category.LEFTOVERS, Safety.REVIEW, "You deleted it already. Android keeps it for 30 days, and until then the gallery can put it back."),
    REMOVED_APPS("removed-apps", "Left by a removed app", Category.LEFTOVERS, Safety.REVIEW, "The app it belongs to is not installed. It may hold files you saved with the app."),
    LOGS("logs", "Logs", Category.LEFTOVERS, Safety.REVIEW, "Notes apps wrote for their developers. Only useful for reporting a problem.");

    /** What changed less than this many milliseconds ago is in use. */
    val idle get() = if (this == UNFINISHED) TimeUnit.DAYS.toMillis(1) else if (safety == Safety.SAFE || category == Category.CACHES) TimeUnit.MINUTES.toMillis(10) else 0
}

/** One thing Clean found. `skipped` says why it can't be ticked now. */
class Junk(val node: Int, val rule: Rule, val skipped: String?)

/** Finds junk in a scan. Reads only the tree, never the storage. */
class Catalog(private val installed: Set<String>, private val now: Long = System.currentTimeMillis()) {
    fun find(tree: ScanTree): List<Junk> {
        val found = ArrayList<Junk>()
        fun visit(node: Int, path: List<String>) {
            for (child in tree.children(node)) {
                if (tree.has(child, Flag.REPORTED) || node == 0 && tree.name(child) == Trash.FOLDER) continue
                val here = path + tree.name(child)
                val rule = rule(tree, child, here)
                // What is inside a match goes with it. An empty thumbnail folder holds a marker file of a few bytes.
                if (rule == Rule.RECEIVED && hasSent(tree, child)) visit(child, here)
                else if (rule != null) { if (tree.size(child) >= 1000) found.add(Junk(child, rule, skipped(tree, child, rule))) }
                else if (tree.has(child, Flag.FOLDER)) visit(child, here)
            }
        }
        visit(0, emptyList())
        return found.sortedByDescending { tree.size(it.node) }
    }

    /** What one path is in the catalog, for a plan that names it. */
    fun rule(tree: ScanTree, node: Int): Rule? = rule(tree, node, tree.path(node).drop(1).map(tree::name))

    /** Why an agent's plan can't take this: the same things that can't be ticked in Clean, and what is in them. */
    fun hold(tree: ScanTree, node: Int): String? {
        val path = tree.path(node).drop(1)
        val received = path.indexOfFirst { rule(tree, it)?.safety == Safety.MANUAL }
        // Clean offers some of what lies in such a folder, as `find` does: "Sent", if there is one.
        if (received >= 0 && !(hasSent(tree, path[received]) && path.drop(received + 1).any { rule(tree, it) != null })) return "macontrol leaves this to the app it belongs to"
        val rule = rule(tree, node)
        // The folder around them takes them along.
        if (rule != Rule.REMOVED_APPS && holdsReceived(tree, node)) return "It holds what you received in WhatsApp. macontrol leaves that to WhatsApp"
        return rule?.let { skipped(tree, node, it) }
    }

    /** Not in a folder where nothing is left, which an old phone may have. One that can't be read may hold something. */
    private fun holdsReceived(tree: ScanTree, node: Int): Boolean =
        tree.children(node).any { tree.has(it, Flag.FOLDER) && (tree.fileCount(it) > 0 || tree.has(it, Flag.UNREADABLE)) && (rule(tree, it) == Rule.RECEIVED || holdsReceived(tree, it)) }

    /** WhatsApp's own copies of what you sent lie inside the folder of what you received. */
    private fun hasSent(tree: ScanTree, node: Int) = tree.children(node).any { tree.name(it).equals("Sent", true) || tree.name(it).equals("Private", true) }

    private fun rule(tree: ScanTree, node: Int, path: List<String>): Rule? {
        val name = path.last().lowercase()
        val top = path.first().lowercase()
        val isFolder = tree.has(node, Flag.FOLDER)
        val whatsApp = path.indexOfFirst { it.equals("WhatsApp", true) || it.equals("WhatsApp Business", true) }
        // The folder of one app: `Android/media/<package>`, or one that an app made at the top.
        val app = if (top == "android" && path.size > 2 && path[1].equals("media", true)) 3 else if (top !in STANDARD) 1 else 0
        if (app == 3 && path.size == 3) return if (isFolder && '.' in name && path[2] !in installed) Rule.REMOVED_APPS else null
        if (isFolder) return when {
            name == ".thumbnails" && path.size <= 3 -> Rule.THUMBNAILS
            whatsApp >= 0 && path.size == whatsApp + 3 && path[whatsApp + 1].equals("Media", true) -> when {
                name == ".statuses" -> Rule.STATUSES
                name.startsWith("whatsapp ") -> Rule.RECEIVED
                else -> null
            }
            whatsApp >= 0 && name == "sent" && path.size == whatsApp + 4 -> Rule.SENT
            name.startsWith("telegram ") && path[path.size - 2].equals("Telegram", true) -> Rule.TELEGRAM
            app > 0 && path.size in app + 1..app + 4 && name in CACHES -> if (app == 3) Rule.CACHE_FOLDERS else Rule.OTHER_CACHES
            app > 0 && path.size in app + 1..app + 4 && name in LOGS -> Rule.LOGS
            else -> null
        }
        return when {
            name.startsWith(".trashed-") -> Rule.GALLERY_TRASH
            name.startsWith(".pending-") || name.substringAfterLast('.') in PARTS -> Rule.UNFINISHED
            // Without a newer one beside it, a dated backup is the only backup.
            whatsApp >= 0 && name.startsWith("msgstore-") && ".db" in name && tree.children(tree.parent(node)).any { tree.name(it).startsWith("msgstore.db", true) } -> Rule.BACKUPS
            (top == "download" || path.size == 1) && name.substringAfterLast('.') in INSTALLERS -> Rule.INSTALLERS
            app > 0 && path.size > app && name.endsWith(".log") -> Rule.LOGS
            else -> null
        }
    }

    /** What was written to a moment ago is in use. */
    private fun skipped(tree: ScanTree, node: Int, rule: Rule): String? {
        if (now - maxOf(tree.changed(node), tree.contents(node).newest) !in 0 until rule.idle) return null
        return if (rule == Rule.UNFINISHED) "Changed in the last day. It may still be downloading" else "Changed in the last 10 minutes"
    }

    private companion object {
        val STANDARD = setOf("alarms", "audiobooks", "dcim", "documents", "download", "movies", "music", "notifications", "pictures", "podcasts", "recordings", "ringtones", "android")
        val CACHES = setOf("cache", ".cache", "caches", ".caches", "tempcache", "imagecache", "image_cache")
        val LOGS = setOf("log", "logs", ".log", ".logs", "debug_log", "crash", "crashlogs")
        val PARTS = setOf("crdownload", "part", "partial")
        val INSTALLERS = setOf("apk", "apks", "xapk", "apkm")
    }
}

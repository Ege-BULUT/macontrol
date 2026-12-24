package dev.macontrol

import dev.macontrol.agent.Plan
import dev.macontrol.apps.App
import dev.macontrol.apps.addApps
import dev.macontrol.apps.leftovers
import dev.macontrol.clean.Catalog
import dev.macontrol.clean.Rule
import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import dev.macontrol.core.sizeText
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class CatalogTest {
    private val now = 1_800_000_000_000
    private val catalog = Catalog(setOf("com.whatsapp", "org.telegram.messenger"), now)

    private fun tree(vararg files: String, changed: Long = 0) = ScanTree("/storage/emulated/0", "Phone").apply {
        for (file in files) {
            var node = 0
            val parts = file.split('/')
            for (part in parts.dropLast(1)) node = children(node).firstOrNull { name(it) == part } ?: add(node, part, 0, Flag.FOLDER, changed = changed)
            add(node, parts.last(), 1000, changed = changed)
        }
        finish()
    }

    private fun found(tree: ScanTree) = catalog.find(tree).associate { tree.filePath(it.node).removePrefix("/storage/emulated/0/") to it.rule }

    @Test fun everyRuleFindsItsJunk() {
        val media = "Android/media/com.whatsapp/WhatsApp"
        val tree = tree(
            "DCIM/.thumbnails/1.jpg", "$media/Media/.Statuses/a.jpg", "$media/Media/WhatsApp Video/Sent/v.mp4", "$media/Media/WhatsApp Audio/a.opus",
            "$media/Databases/msgstore-2026-12-20.1.db.crypt15", "$media/Databases/msgstore.db.crypt15", "Android/media/org.telegram.messenger/Telegram/Telegram Video/v.mp4",
            "Android/media/com.gone.app/file.bin", "Download/app.apk", "Download/film.mkv.crdownload", "Pictures/.trashed-1800000000-a.jpg", "SomeApp/logs/today.txt", "SomeApp/cache/x",
        )
        assertEquals(
            mapOf(
                "DCIM/.thumbnails" to Rule.THUMBNAILS, "$media/Media/.Statuses" to Rule.STATUSES, "$media/Media/WhatsApp Video/Sent" to Rule.SENT,
                "$media/Media/WhatsApp Audio" to Rule.RECEIVED, "$media/Databases/msgstore-2026-12-20.1.db.crypt15" to Rule.BACKUPS,
                "Android/media/org.telegram.messenger/Telegram/Telegram Video" to Rule.TELEGRAM, "Android/media/com.gone.app" to Rule.REMOVED_APPS,
                "Download/app.apk" to Rule.INSTALLERS, "Download/film.mkv.crdownload" to Rule.UNFINISHED, "Pictures/.trashed-1800000000-a.jpg" to Rule.GALLERY_TRASH,
                "SomeApp/logs" to Rule.LOGS, "SomeApp/cache" to Rule.CACHE_FOLDERS,
            ),
            found(tree),
        )
    }

    /** The bug it catches: someone's own files are offered as junk because of their name. */
    @Test fun yourOwnFilesAreNotJunk() {
        assertTrue(found(tree(
            "DCIM/Camera/1.jpg", "Documents/cache/thesis.docx", "Documents/logs/diary.txt", "Documents/server.log", "Pictures/Sent/1.jpg", "Music/Cache/song.mp3",
            "Documents/app.apk", "Download/holiday.zip", "macontrol Trash/2026-12-24 21.00.00/cache/x", "macontrol Trash/2026-12-24 21.00.00/a.part", "Android/media/com.whatsapp/WhatsApp/Databases/msgstore.db.crypt15",
        )).isEmpty())
    }

    @Test fun whatChangedAMomentAgoIsLeftAlone() {
        assertTrue(catalog.find(tree("DCIM/.thumbnails/1.jpg", changed = now - 60_000)).single().skipped != null)
        assertTrue(catalog.find(tree("DCIM/.thumbnails/1.jpg", changed = now - 3_600_000)).single().skipped == null)
        assertTrue(catalog.find(tree("Download/a.part", changed = now - 3_600_000)).single().skipped != null)
    }

    @Test fun anAppsMediaFolderIsCountedOnce() {
        val app = App("com.whatsapp", "WhatsApp", "2", isSystem = false, isEnabled = true, hasScreen = true, code = 50, data = 1300, cache = 7, installed = 0, used = 0)
        val tree = ScanTree("/storage/emulated/0", "Phone")
        val media = tree.add(tree.add(tree.add(0, "Android", 0, Flag.FOLDER), "media", 0, Flag.FOLDER), "com.whatsapp", 0, Flag.FOLDER)
        tree.add(media, "a.jpg", 1000)
        tree.addApps(listOf(app))
        tree.finish()
        assertEquals(1357, tree.size(0))
        val reported = tree.find("/storage/emulated/0/Apps/WhatsApp/Data")!!
        assertEquals(300, tree.size(reported))
        assertFalse(tree.isFile(reported))
    }

    @Test fun leftoversCarryTheAppsName() {
        val app = App("com.sketch.book", "Sketch Book", "2", isSystem = false, isEnabled = true, hasScreen = true, code = 50, data = 0, cache = 0, installed = 0, used = 0)
        val tree = tree("SketchBook/a.png", "Pictures/Sketch Book/b.png", "Sketches/c.png", "Books/d.epub")
        assertEquals(listOf("/storage/emulated/0/SketchBook", "/storage/emulated/0/Pictures/Sketch Book"), leftovers(app, tree).map(tree::filePath))
    }

    /** The bug it catches: removing a camera app offers all your photos as its leftovers. */
    @Test fun aCameraAppDoesNotOwnYourPhotos() {
        val app = App("org.example.cam", "Camera", "2", isSystem = false, isEnabled = true, hasScreen = true, code = 50, data = 0, cache = 0, installed = 0, used = 0)
        assertEquals(emptyList<Int>(), leftovers(app, tree("DCIM/Camera/1.jpg", "Pictures/Camera/2.jpg")))
    }

    private fun plan(text: String, tree: ScanTree) = Plan.read(text, "1", now, tree, catalog) { if (it.toString().endsWith("/DCIM")) "macontrol never removes your DCIM folder" else null }

    /** The bug it catches: an agent decides by itself what is ticked, how large it is or that it is safe. */
    @Test fun anAgentsWordsAboutAnItemCountForNothing() {
        val tree = tree("DCIM/Camera/1.jpg", "Download/film.mkv", "DCIM/.thumbnails/1.jpg")
        val plan = plan(
            """{"title":"Make\nroom","agent":"Claude Code","items":[{"path":"/sdcard/DCIM","reason":"old","ticked":true,"safety":"safe","bytes":1},
               {"path":"/storage/emulated/0/Download/film.mkv","reason":"Watched","ticked":true,"safety":"safe"},{"path":"/sdcard/nothing"}],"rules":["thumbnails","nonsense"]}""", tree,
        )
        assertEquals("Makeroom", plan.title)
        assertEquals(listOf("macontrol never removes your DCIM folder", null, null), plan.items.map { it.hold })
        assertEquals(2000L, plan.items.first().bytes)
        assertEquals(listOf("/storage/emulated/0/DCIM/.thumbnails"), plan.chosen.map { it.path.toString() })
        assertEquals(listOf("Nothing found at /sdcard/nothing", "No rule is called nonsense"), plan.problems)
        val held = plan.items.first().path
        assertFalse(plan.toggled(held).items.first().isTicked)
    }

    @Test fun aPlanWithoutAnythingIsRefused() {
        assertThrows(IllegalArgumentException::class.java) { plan("""{"items":[]}""", tree("a")) }
        assertThrows(IllegalArgumentException::class.java) { plan("hello", tree("a")) }
        assertThrows(IllegalArgumentException::class.java) { plan("""{"items":[{"path":"/sdcard"}]}""", tree("a")) }
        assertThrows(IllegalArgumentException::class.java) { plan("""{"items":[{"path":"/sdcard/../../data"}]}""", tree("a")) }
    }

    @Test fun sizesReadLikeTheMacs() {
        assertEquals(listOf("0 B", "999 B", "1 KB", "562.4 MB", "213.81 GB", "11.1 GB", "1 MB", "1 TB"), listOf(0L, 999, 1000, 562_400_000, 213_810_000_000, 11_100_000_000, 999_990, 1_000_000_000_000).map(::sizeText))
    }
}

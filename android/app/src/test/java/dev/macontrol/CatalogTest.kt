package dev.macontrol

import dev.macontrol.agent.Plan
import dev.macontrol.apps.App
import dev.macontrol.apps.addApps
import dev.macontrol.apps.app
import dev.macontrol.apps.leftovers
import dev.macontrol.clean.Catalog
import dev.macontrol.clean.Rule
import dev.macontrol.clean.Safety
import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import dev.macontrol.core.sizeText
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.file.Paths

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
                "SomeApp/logs" to Rule.LOGS, "SomeApp/cache" to Rule.OTHER_CACHES,
            ),
            found(tree),
        )
    }

    /** The bug it catches: someone's own files are offered as junk because of their name. */
    @Test fun yourOwnFilesAreNotJunk() {
        assertTrue(found(tree(
            "DCIM/Camera/1.jpg", "Documents/cache/thesis.docx", "Documents/logs/diary.txt", "Documents/server.log", "Pictures/Sent/1.jpg", "Music/Cache/song.mp3",
            "Documents/app.apk", "Download/holiday.zip", "macontrol Trash/2026-12-24 21.00.00/cache/x", "macontrol Trash/2026-12-24 21.00.00/a.part", "WhatsApp/Databases/msgstore-2026-12-20.1.db.crypt15", "Android/media/com.whatsapp/WhatsApp/Databases/msgstore.db.crypt15",
        )).isEmpty())
    }

    /** The bug it catches: a folder of a backup is ticked before anyone looks, because an app would make one of that name again. */
    @Test fun onlyACacheInAnAppsOwnFolderIsSafe() {
        val tree = tree("Android/media/com.whatsapp/cache/x", "Backup/Old laptop/Projects/cache/x", "geocaching/caches/x")
        assertEquals(
            mapOf("Android/media/com.whatsapp/cache" to Safety.SAFE, "Backup/Old laptop/Projects/cache" to Safety.REVIEW, "geocaching/caches" to Safety.REVIEW),
            found(tree).mapValues { it.value.safety },
        )
    }

    @Test fun whatChangedAMomentAgoIsLeftAlone() {
        assertTrue(catalog.find(tree("DCIM/.thumbnails/1.jpg", changed = now - 60_000)).single().skipped != null)
        assertTrue(catalog.find(tree("DCIM/.thumbnails/1.jpg", changed = now - 3_600_000)).single().skipped == null)
        assertTrue(catalog.find(tree("Download/a.part", changed = now - 3_600_000)).single().skipped != null)
    }

    /** The bug it catches: the date of the folder at the top is old, so a cache in use looks like junk. */
    @Test fun whatChangedDeepInsideCountsToo() {
        val tree = tree("SomeApp/cache/a/b")
        tree.add(tree.find("/storage/emulated/0/SomeApp/cache/a")!!, "c", 1000, changed = now - 1000)
        assertEquals("Changed in the last 10 minutes", catalog.find(tree).single().skipped)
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

    private fun plan(text: String, tree: ScanTree) = Plan.read(text, "1", now, tree, Paths.get("/storage/emulated/0"), catalog) { if (it.toString().endsWith("/DCIM")) "macontrol never removes your DCIM folder" else null }

    /** The bug it catches: an agent decides by itself what is ticked, how large it is or that it is safe. */
    @Test fun anAgentsWordsAboutAnItemCountForNothing() {
        val tree = tree("DCIM/Camera/1.jpg", "Download/film.mkv", "DCIM/.thumbnails/1.jpg")
        val plan = plan(
            """{"title":"Make\nroom\u202e","agent":"Claude Code","items":[{"path":"/sdcard/DCIM","reason":"old","ticked":true,"safety":"safe","bytes":1},
               {"path":"/storage/emulated/0/Download/film.mkv","reason":"Watched","ticked":true,"safety":"safe"},{"path":"/sdcard/nothing"}],"rules":["thumbnails","nonsense"]}""", tree,
        )
        assertEquals("Make room", plan.title)
        assertEquals(listOf("macontrol never removes your DCIM folder", null, null), plan.items.map { it.hold })
        assertEquals(2000L, plan.items.first().bytes)
        assertEquals(listOf("/storage/emulated/0/DCIM/.thumbnails"), plan.chosen.map { it.path.toString() })
        assertEquals(listOf("Nothing found at /sdcard/nothing", "No rule is called nonsense"), plan.problems)
        val held = plan.items.first().path
        assertFalse(plan.toggled(held).items.first().isTicked)
    }

    /** The bug it catches: the reason is about a photo on the phone, and its copy on the memory card goes. */
    @Test fun sdcardIsNeverTheMemoryCard() {
        val card = ScanTree("/storage/1234-5678", "Card").apply { add(0, "a.jpg", 1000); add(0, "b.jpg", 1000); finish() }
        val plan = plan("""{"items":[{"path":"/sdcard/a.jpg","reason":"The card has a copy"},{"path":"/storage/1234-5678/b.jpg"}]}""", card)
        assertEquals(listOf("/storage/1234-5678/b.jpg"), plan.items.map { it.path.toString() })
        assertEquals(listOf("Nothing found at /sdcard/a.jpg"), plan.problems)
    }

    /** The bug it catches: something the user left unticked goes with the ticked folder around it. */
    @Test fun aFolderAndWhatIsInItAreOneChoice() {
        val tree = tree("SomeApp/cache/keep/a", "SomeApp/cache/b", "DCIM/Camera/1.jpg")
        val plan = plan("""{"items":["/sdcard/SomeApp/cache/keep","/sdcard/SomeApp/cache","/sdcard/DCIM","/sdcard/DCIM/Camera"]}""", tree)
        assertEquals(setOf("/storage/emulated/0/SomeApp/cache", "/storage/emulated/0/DCIM", "/storage/emulated/0/DCIM/Camera"), plan.items.map { it.path.toString() }.toSet())
        assertEquals(1, plan.problems.size)
    }

    /** The bug it catches: an agent gets by name what Clean would not let the user tick. */
    @Test fun aPlanCantTakeWhatCleanLeavesAlone() {
        val media = "Android/media/com.whatsapp/WhatsApp/Media"
        val tree = tree("$media/WhatsApp Audio/a.opus", "SomeApp/cache/a", "Download/a.part", changed = now - 60_000)
        val plan = plan("""{"items":["/sdcard/$media/WhatsApp Audio","/sdcard/SomeApp/cache","/sdcard/Download/a.part"]}""", tree)
        assertEquals(3, plan.items.count { it.hold != null })
        assertTrue(plan.chosen.isEmpty())
        assertTrue(plan("""{"items":["/sdcard/$media/WhatsApp Audio/a.opus"]}""", tree).items.single().hold != null)
    }

    /** The bug it catches: with "Sent" in it, as almost always, the folder of received photos was unknown to macontrol; and the folder around it took it along. */
    @Test fun aPlanCantTakeReceivedPhotosAnyOtherWay() {
        val media = "Android/media/com.whatsapp/WhatsApp/Media"
        val tree = tree("$media/WhatsApp Images/1.jpg", "$media/WhatsApp Images/Sent/2.jpg", "$media/WhatsApp Images/.trashed-1800000000-3.jpg", "Android/media/com.gone.app/WhatsApp/Media/WhatsApp Images/4.jpg")
        assertEquals(setOf("$media/WhatsApp Images/Sent", "$media/WhatsApp Images/.trashed-1800000000-3.jpg", "Android/media/com.gone.app"), found(tree).keys)
        fun hold(path: String) = plan("""{"items":["/sdcard/$path"]}""", tree).items.single().hold
        for (path in listOf("$media/WhatsApp Images", "$media/WhatsApp Images/1.jpg", media, "Android/media/com.whatsapp")) assertTrue(path, hold(path) != null)
        for (path in found(tree).keys + "$media/WhatsApp Images/Sent/2.jpg") assertEquals(path, null, hold(path))
    }

    /** The bug it catches: the empty folders of an old WhatsApp stay for good, "because they hold what you received". */
    @Test fun anEmptyWhatsAppFolderCanGo() {
        val tree = tree("Download/a.txt")
        val whatsApp = tree.add(0, "WhatsApp", 0, Flag.FOLDER)
        tree.add(tree.add(whatsApp, "Media", 0, Flag.FOLDER), "WhatsApp Images", 0, Flag.FOLDER)
        tree.finish()
        assertEquals(null, plan("""{"items":["/sdcard/WhatsApp"]}""", tree).items.single().hold)
    }

    /** The bug it catches: "Show App" on the map opens another app of the same name, with the button that uninstalls it. */
    @Test fun twoAppsOfOneNameAreTwoApps() {
        fun app(id: String, code: Long) = App(id, "Calculator", "1", isSystem = false, isEnabled = true, hasScreen = true, code = code, data = 0, cache = 0, installed = 0, used = 0)
        val apps = listOf(app("a.none", 0), app("a.calculator", 1000), app("b.calculator", 2000))
        val tree = tree("Apps/mine.txt").apply { addApps(apps); finish() }
        val pieces = tree.children(tree.children(0).last())
        assertEquals(listOf("a.calculator", "b.calculator"), pieces.map { tree.app(it, apps)?.id })
        assertEquals("b.calculator", tree.app(tree.children(pieces.last()).single(), apps)?.id)
        assertEquals(null, tree.app(tree.parent(pieces.last()), apps))
        // A folder of that name is not what Android reports.
        assertEquals(listOf(false), tree.findAll(listOf("/storage/emulated/0/Apps")).map { tree.has(it, Flag.REPORTED) })
    }

    /** The bug it catches: Android ends the app, and what the user had unticked is ticked again. */
    @Test fun ticksSurviveBeingReadAgain() {
        val text = """{"items":["/sdcard/Android/media/com.whatsapp/cache","/sdcard/Download/film.mkv","/sdcard/DCIM"]}"""
        val tree = tree("Android/media/com.whatsapp/cache/a", "Download/film.mkv", "DCIM/1.jpg")
        val before = plan(text, tree).let { plan -> plan.items.fold(plan) { all, item -> all.toggled(item.path) } }
        assertEquals(listOf("film.mkv"), before.chosen.map { it.path.fileName.toString() })
        val ticks = before.items.associate { it.path.toString() to it.isTicked } + ("/storage/emulated/0/DCIM" to true)
        assertEquals(before.chosen.map { it.path }, plan(text, tree).ticked(ticks).chosen.map { it.path })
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

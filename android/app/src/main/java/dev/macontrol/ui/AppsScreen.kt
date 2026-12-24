package dev.macontrol.ui

import android.content.ClipData
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.ClipEntry
import androidx.compose.ui.platform.LocalClipboard
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.core.graphics.drawable.toBitmap
import dev.macontrol.BuildConfig
import dev.macontrol.Model
import dev.macontrol.apps.App
import dev.macontrol.apps.PreinstalledApps
import dev.macontrol.apps.leftovers
import dev.macontrol.core.countText
import dev.macontrol.core.sizeText
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.Instant

private enum class AppSort(val title: String) { SIZE("Size"), NAME("Name"), USED("Last used") }

@Composable
fun AppIcon(model: Model, id: String, size: Int) {
    val icon by produceState<ImageBitmap?>(null, id) { value = withContext(Dispatchers.IO) { model.apps.icon(id)?.toBitmap(144, 144)?.asImageBitmap() } }
    Box(Modifier.size(size.dp)) { icon?.let { Image(it, null, Modifier.fillMaxSize()) } }
}

@Composable
fun AppsScreen(model: Model, isDebloat: Boolean, actions: Actions) = Column(Modifier.fillMaxSize()) {
    var query by rememberSaveable { mutableStateOf("") }
    var sort by rememberSaveable { mutableStateOf(AppSort.SIZE) }
    Choice(listOf(false, true), isDebloat, { if (it) "Debloat" else "Uninstall" }, Modifier.padding(horizontal = EDGE)) { actions.go(if (it) Page.DEBLOAT else Page.UNINSTALL) }
    val installed = model.installed ?: return@Column Waiting(model, "Scan to list your apps.")
    val all = if (isDebloat) PreinstalledApps.shown(installed) else installed.filter { !it.isSystem && it.id != BuildConfig.APPLICATION_ID }
    val apps = all.filter { query.isBlank() || it.name.contains(query, true) || it.id.contains(query, true) }.let { apps ->
        when (sort) {
            AppSort.SIZE -> apps.sortedByDescending { it.size }
            AppSort.NAME -> apps.sortedBy { it.name.lowercase() }
            AppSort.USED -> apps.sortedBy { it.used }
        }
    }
    LazyColumn(Modifier.weight(1f)) {
        item("head") {
            Column(Modifier.padding(horizontal = EDGE, vertical = 12.dp), Arrangement.spacedBy(10.dp)) {
                if (isDebloat) Text("Apps this phone came with. Android lets you turn them off here; removing one takes a computer.", color = colors.quiet, style = Type.body)
                SearchField(query, "Search apps") { query = it }
                if (model.canReadUsage) Choice(AppSort.entries, sort, { it.title }) { sort = it }
                else Card {
                    Text("Sizes are hidden", color = colors.text, style = Type.strong)
                    Quiet("With usage access, Android tells macontrol how much each app takes up and when you last opened it.")
                    SideButton("Allow Usage Access…", Modifier.padding(top = 10.dp)) { actions.askForUsage() }
                }
            }
        }
        if (apps.isEmpty()) item("none") { Empty(Icons.apps, if (query.isBlank()) "No apps here" else "Nothing matches", if (query.isBlank()) "You have not installed any app yet." else "No app here matches \"$query\".") }
        if (!isDebloat) items(apps, { it.id }) { AppRow(model, it, usedText(it), actions) }
        else for ((title, section) in listOf(
            "You can turn these off" to apps.filter { it.isEnabled && PreinstalledApps.note(it.id)?.isNeeded == false },
            "macontrol does not know these" to apps.filter { it.isEnabled && PreinstalledApps.note(it.id) == null },
            "Turned off" to apps.filter { !it.isEnabled },
            "Keep these" to apps.filter { it.isEnabled && PreinstalledApps.note(it.id)?.isNeeded == true },
        )) if (section.isNotEmpty()) {
            item(title) { SectionTitle(title, countText(section.size, "app"), Modifier.padding(top = 8.dp)); Line() }
            items(section, { it.id }) { AppRow(model, it, PreinstalledApps.note(it.id)?.what ?: it.id, actions) }
        }
    }
}

private fun usedText(app: App): String {
    if (app.used == 0L) return if (app.size < 0) app.id else "No use on record"
    val days = (System.currentTimeMillis() - app.used) / 86_400_000
    return if (days < 1) "Used today" else if (days < 60) "Used ${countText(days.toInt(), "day")} ago" else "Not used for ${days / 30} months"
}

@Composable
private fun AppRow(model: Model, app: App, detail: String, actions: Actions) = Column {
    ItemRow(app.name, detail, app.size, isSentence = true, onClick = { actions.showApp(app.id) }, leading = { AppIcon(model, app.id, 40) }, trailing = { Icon(Icons.forward, null, Modifier.size(16.dp), colors.quiet) })
    Line(inset = true)
}

/** One app: what it takes up, what it leaves behind, and the way to remove it. */
@Composable
fun AppScreen(model: Model, id: String, actions: Actions) {
    if (model.installed == null) return Waiting(model, "Scan to see this app.")
    val app = model.installed.orEmpty().firstOrNull { it.id == id } ?: return Empty(Icons.apps, "This app is gone", "It is no longer installed.")
    val tree = model.tree
    val known = PreinstalledApps.note(id)
    val left = remember(tree, model.revision, id) { if (tree == null || app.isSystem) emptyList() else leftovers(app, tree) }
    var chosen by remember(tree, id) { mutableStateOf(emptySet<Int>()) }
    val media by produceState(0L, id, tree) { value = model.media(id) }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(bottom = 20.dp), Arrangement.spacedBy(14.dp)) {
        Row(Modifier.padding(horizontal = EDGE), Arrangement.spacedBy(14.dp), Alignment.CenterVertically) {
            AppIcon(model, id, 60)
            Column(Modifier.weight(1f)) {
                Text(app.name, color = colors.text, style = Type.heading)
                Quiet(listOfNotNull(app.version?.let { "Version $it" }, id).joinToString(" · "))
                Quiet(if (app.isEnabled) (if (app.size < 0) "Installed ${dateText(Instant.ofEpochMilli(app.installed))}" else usedText(app)) else "Turned off")
            }
        }
        if (known != null) Note(known.what, modifier = Modifier.padding(horizontal = EDGE))
        if (app.size >= 0) Card(Modifier.padding(horizontal = 12.dp)) {
            Text(sizeText(app.size), color = colors.text, style = Type.figure)
            for ((name, size) in listOf("App" to app.code, "Data" to app.data, "Cache" to app.cache)) Column(Modifier.padding(top = 8.dp), Arrangement.spacedBy(4.dp)) {
                Row { Text(name, Modifier.weight(1f), colors.text, style = Type.body); Text(sizeText(size), color = colors.quiet, style = Type.number) }
                ShareBar(if (app.size > 0) size.toDouble() / app.size else 0.0)
            }
        }
        if (!app.isSystem) Uninstall(model, app, media, left, chosen, { chosen = it }, actions)
        else if (known?.isNeeded == true) Note("Keep this one. Without it the phone stops working properly.", Icons.lock, colors.review, Modifier.padding(horizontal = EDGE))
        else Debloat(app, actions)
    }
}

@Composable
private fun Uninstall(model: Model, app: App, media: Long, left: List<Int>, chosen: Set<Int>, choose: (Set<Int>) -> Unit, actions: Actions) {
    val tree = model.tree
    if (tree != null && left.isNotEmpty()) Column {
        SectionTitle("Stays behind", sizeText(left.sumOf(tree::size)))
        Line()
        for (node in left) {
            ItemRow(
                tree.name(node), tree.filePath(tree.parent(node)), tree.size(node), Modifier.toggleable(node in chosen, role = Role.Checkbox) { choose(if (it) chosen + node else chosen - node) },
                leading = { CheckMark(node in chosen) },
            )
            Line(inset = true)
        }
        Quiet("These folders carry the app's name and may hold files of your own. Tick what should go too: it is shown once more when the app is gone, and then ${if (model.isHardcore) "is deleted permanently" else "moves to the Trash"}.", Modifier.padding(horizontal = EDGE, vertical = 8.dp))
    }
    if (media > 0) Note(
        "Android deletes ${sizeText(media)} of files in Android/media/${app.id} together with the app. They don't go to the Trash. Copy out what you want to keep first.", Icons.warning, colors.review,
        Modifier.padding(horizontal = EDGE),
    )
    Quiet("Android asks you once more and deletes the app with its data. Uninstalling can't be undone, but you can install the app again.", Modifier.padding(horizontal = EDGE))
    MainButton("Uninstall…", Modifier.padding(horizontal = EDGE).fillMaxWidth(), isDanger = true) {
        // Made now: a scan that ends while Android asks would number the folders anew.
        val rest = model.removal(chosen)
        actions.uninstall(app.id) { model.show(rest) }
    }
}

@Composable
private fun Debloat(app: App, actions: Actions) = Column(Modifier.padding(horizontal = 12.dp), Arrangement.spacedBy(14.dp)) {
    Card {
        Text(if (app.isEnabled) "Turn it off" else "It is turned off", color = colors.text, style = Type.heading)
        Quiet(
            if (app.isEnabled) "Android's page for this app has a Disable button. The app stops running and leaves the home screen, and its updates can be removed. You can turn it on again there."
            else "Turn it on again on Android's page for this app.", Modifier.padding(vertical = 6.dp),
        )
        MainButton("Open App Info…") { actions.showInfo(app.id) }
    }
    Card {
        Text("Remove it with a computer", color = colors.text, style = Type.heading)
        Quiet("Android lets no app remove one that came with the phone. A computer can, for your user: connect it with a cable, turn on USB debugging, and run this.", Modifier.padding(vertical = 6.dp))
        Command(PreinstalledApps.removeCommand(app.id))
        Quiet("It frees little, since the phone keeps its own copy. That copy is why you can get it back:", Modifier.padding(vertical = 6.dp))
        Command(PreinstalledApps.restoreCommand(app.id))
    }
}

/** A command to run on a computer, with a button that copies it. */
@Composable
fun Command(text: String) {
    val clipboard = LocalClipboard.current
    val scope = rememberCoroutineScope()
    var isCopied by remember(text) { mutableStateOf(false) }
    Column {
        SelectionContainer { Text(text, color = colors.text, style = Type.small.copy(fontFamily = FontFamily.Monospace)) }
        LinkButton(if (isCopied) "Copied" else "Copy", Modifier.align(Alignment.End)) {
            scope.launch { clipboard.setClipEntry(ClipEntry(ClipData.newPlainText("Command", text))); isCopied = true }
        }
    }
}

package dev.macontrol.ui

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import dev.macontrol.Model
import dev.macontrol.agent.Plan
import dev.macontrol.clean.Category
import dev.macontrol.clean.Junk
import dev.macontrol.clean.Safety
import dev.macontrol.core.countText
import dev.macontrol.core.sizeText
import dev.macontrol.safety.Entry
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

/** The page of a screen that has nothing yet: a scan under way, a problem, or a button to start. */
@Composable
fun Waiting(model: Model, text: String) {
    val progress = model.progress ?: return Empty(Icons.search, if (model.problem == null) "Nothing scanned yet" else "The scan stopped", model.problem ?: text, "Scan") { model.scan() }
    Column(Modifier.fillMaxWidth().padding(vertical = 72.dp), Arrangement.spacedBy(12.dp), Alignment.CenterHorizontally) {
        CircularProgressIndicator(Modifier.size(32.dp), strokeWidth = 3.dp)
        Text("Scanning…", color = colors.text, style = Type.heading)
        Text("${countText(progress.files, "file")}, ${sizeText(progress.bytes)}", color = colors.quiet, style = Type.number)
    }
}

// Overview

@Composable
fun OverviewScreen(model: Model, map: MapState, actions: Actions) = Column(
    Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 14.dp).padding(bottom = 18.dp), Arrangement.spacedBy(14.dp),
) {
    UpdateCard(model, actions)
    val plan = model.plan
    if (plan?.state == Plan.State.WAITING) Card(Modifier.clickable { actions.go(Page.AGENT) }) {
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.agent, null, Modifier.size(26.dp), colors.accent)
            Column(Modifier.weight(1f)) {
                Text(plan.title, color = colors.text, style = Type.heading)
                Quiet("${plan.agent} prepared this. ${countText(plan.items.size)} waiting for you.")
            }
            Icon(Icons.forward, null, Modifier.size(18.dp), colors.quiet)
        }
    }
    Card {
        val used = maxOf(0, model.total - model.free)
        Row(horizontalArrangement = Arrangement.spacedBy(9.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.storage, null, Modifier.size(24.dp), colors.text)
            Text(if (model.volume?.isPrimary != false) model.deviceName else model.volume!!.name, Modifier.weight(1f), colors.text, style = Type.heading, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        Row(Modifier.padding(top = 8.dp, bottom = 10.dp), Arrangement.spacedBy(9.dp)) {
            Text(sizeText(model.free), Modifier.alignByBaseline(), colors.text, style = Type.figure)
            Text("available of ${sizeText(model.total)}", Modifier.alignByBaseline(), colors.quiet, style = Type.body)
        }
        ShareBar(if (model.total > 0) used.toDouble() / model.total else 0.0, height = 12)
        Quiet("${sizeText(used)} used", Modifier.padding(top = 9.dp))
        if (model.trashSize > 0) Note("${sizeText(model.trashSize)} of it is in macontrol's Trash and comes back when you empty it.", modifier = Modifier.padding(top = 6.dp))
        if (model.volumes.size > 1) Choice(model.volumes, model.volume ?: model.volumes.first(), { it.name }, Modifier.padding(top = 14.dp)) { model.choose(it) }
    }
    val tree = model.tree
    if (tree == null || model.progress != null) return@Column Card { Waiting(model, "Scan to see what takes up space.") }
    Card(padding = PaddingValues(top = 8.dp, bottom = 12.dp)) {
        Row(Modifier.padding(start = 18.dp, end = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Text("Largest in ${tree.name(0)}", Modifier.weight(1f), colors.text, style = Type.heading, maxLines = 1, overflow = TextOverflow.Ellipsis)
            LinkButton("Open Disk Map") { map.open(0); actions.go(Page.MAP) }
        }
        val largest = remember(tree, model.revision) { tree.sortedChildren(0).filter { tree.size(it) > 0 }.take(6) }
        for (node in largest) Column(
            Modifier.fillMaxWidth().clickable(onClickLabel = "Open in Disk Map") {
                if (tree.isExpandable(node)) map.open(node) else { map.open(0); map.pick = Pick(node, 0) }
                actions.go(Page.MAP)
            }.padding(horizontal = 18.dp, vertical = 8.dp), Arrangement.spacedBy(6.dp),
        ) {
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                Icon(icon(tree, node), null, Modifier.size(22.dp), colors.accent)
                Text(tree.name(node), Modifier.weight(1f), colors.text, style = Type.body, maxLines = 1, overflow = TextOverflow.MiddleEllipsis)
                Text(sizeText(tree.size(node)), color = colors.quiet, style = Type.number)
            }
            ShareBar(tree.size(node).toDouble() / tree.size(largest.first()), Modifier.padding(start = 34.dp))
        }
    }
    Card {
        val safe = model.junk.filter { it.rule.safety == Safety.SAFE && it.skipped == null }
        Row(horizontalArrangement = Arrangement.spacedBy(9.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.clean, null, Modifier.size(24.dp), colors.text)
            Text("Clean", color = colors.text, style = Type.heading)
        }
        if (safe.isEmpty()) Quiet(if (model.junk.isEmpty()) "Nothing to clean right now." else "${countText(model.junk.size)} to look through, none of it certain to be junk.", Modifier.padding(top = 6.dp))
        else {
            Text(sizeText(safe.sumOf { tree.size(it.node) }), Modifier.padding(top = 6.dp), colors.text, style = Type.figure)
            Quiet("safe to clean in ${countText(safe.size)}")
        }
        MainButton("Review in Clean", Modifier.padding(top = 14.dp)) { actions.go(Page.CLEAN) }
    }
    if (plan?.state != Plan.State.WAITING) Card(Modifier.clickable { actions.go(Page.AGENT) }) {
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.computer, null, Modifier.size(24.dp), colors.text)
            Column(Modifier.weight(1f)) {
                Text("Agent", color = colors.text, style = Type.heading)
                Quiet("Let an agent on your computer prepare a plan. You decide here.")
            }
            Icon(Icons.forward, null, Modifier.size(18.dp), colors.quiet)
        }
    }
    UpdateSettings(model)
}

// Clean

private fun icon(category: Category): ImageVector = when (category) {
    Category.CACHES -> Icons.stack
    Category.MESSAGES -> Icons.chat
    Category.DOWNLOADS -> Icons.download
    Category.LEFTOVERS -> Icons.file
}

@Composable
fun CleanScreen(model: Model, map: MapState, actions: Actions) = Column(Modifier.fillMaxSize()) {
    Parts(Page.CLEAN, actions)
    val tree = model.tree
    if (tree == null || model.progress != null) return@Column Scrolling { Waiting(model, "Scan to see what can be cleaned.") }
    val caches = model.installed.orEmpty().sumOf { maxOf(0, it.cache) }
    val total = model.junk.filter { it.skipped == null && it.rule.safety != Safety.MANUAL }.sumOf { tree.size(it.node) }
    LazyColumn(Modifier.weight(1f)) {
        item("head") {
            Column(Modifier.padding(horizontal = EDGE).padding(top = 14.dp, bottom = 14.dp)) {
                Text(if (total + caches == 0L) "Nothing to clean right now" else "${sizeText(total + caches)} can be cleaned", color = colors.text, style = Type.heading)
                Quiet(if (model.junk.isEmpty()) "No thumbnails, installers, logs or leftovers were found." else if (model.junk.none { it.rule.safety == Safety.SAFE }) "None of it is certain to be junk, so nothing is ticked." else "Safe items are ticked; the rest wait for you.")
            }
        }
        item("caches") {
            Card(Modifier.padding(horizontal = 12.dp).padding(bottom = 8.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.apps, null, Modifier.size(24.dp), colors.accent)
                    Text("Caches inside apps", Modifier.weight(1f), colors.text, style = Type.strong)
                    if (model.canReadUsage) Text(sizeText(caches), color = colors.text, style = Type.number)
                }
                Quiet(
                    if (!model.canReadUsage) "Allow usage access to see their size." else "Android clears them for all apps at once and asks you first. They can't be put back; apps make them again.",
                    Modifier.padding(top = 4.dp),
                )
                Row(Modifier.padding(top = 12.dp)) {
                    if (model.canReadUsage) SideButton("Clear with Android…", isEnabled = caches > 0) { actions.clearCaches() } else SideButton("Allow Usage Access…") { actions.askForUsage() }
                }
            }
        }
        for (category in Category.entries) {
            val found = model.junk.filter { it.rule.category == category }
            if (found.isEmpty()) continue
            val open = found.filter { it.skipped == null && it.rule.safety != Safety.MANUAL }.map { it.node }
            item(category) {
                SectionTitle(category.title, countText(found.size), Modifier.padding(top = 10.dp)) {
                    if (open.isNotEmpty()) {
                        val isAll = open.all { it in model.ticked }
                        LinkButton(if (isAll) "Deselect All" else "Select All") { model.ticked = if (isAll) model.ticked - open.toSet() else model.ticked + open }
                    }
                }
                Line()
            }
            items(found, { it.node }) { JunkRow(model, map, it, actions, icon(category)) }
        }
    }
    if (model.junk.isEmpty()) return@Column
    Column {
        Line()
        Row(Modifier.fillMaxWidth().padding(horizontal = EDGE, vertical = 10.dp), Arrangement.spacedBy(12.dp), Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(if (model.ticked.isEmpty()) "Nothing selected" else "${model.ticked.size} selected, ${sizeText(model.ticked.sumOf(tree::size))}", color = colors.text, style = Type.strong)
                Quiet(if (model.isHardcore) "They skip the Trash." else "They go to the Trash first.")
            }
            MainButton("Review…", isEnabled = model.ticked.isNotEmpty(), isDanger = model.isHardcore) { model.show(model.removal(model.ticked, isJunk = true)) }
        }
    }
}

@Composable
private fun JunkRow(model: Model, map: MapState, junk: Junk, actions: Actions, symbol: ImageVector) {
    val tree = model.tree ?: return
    if (junk.node >= tree.count) return
    val isManual = junk.rule.safety == Safety.MANUAL
    val isOpen = junk.skipped == null && !isManual
    val isTicked = junk.node in model.ticked
    var isExplained by remember(junk) { mutableStateOf(false) }
    Column {
        ItemRow(
            tree.name(junk.node), tree.filePath(tree.parent(junk.node)).removePrefix(tree.rootPath).ifEmpty { "/" }, tree.size(junk.node),
            if (isOpen) Modifier.toggleable(isTicked, role = Role.Checkbox) { model.ticked = if (it) model.ticked + junk.node else model.ticked - junk.node } else Modifier.clickable { isExplained = !isExplained },
            leading = { if (isManual) Icon(symbol, null, Modifier.size(22.dp), colors.quiet) else CheckMark(isTicked, isOpen) },
            badge = { SafetyBadge(junk.rule.safety) },
            notes = {
                Quiet(junk.rule.title)
                if (junk.skipped != null) Note("Skipped: ${junk.skipped}", Icons.info, colors.review)
                if (isExplained) Quiet(junk.rule.note, Modifier.padding(top = 4.dp))
                if (isExplained) LinkButton("Show on Disk Map") {
                    map.open(tree.parent(junk.node))
                    map.pick = Pick(junk.node, tree.parent(junk.node))
                    actions.go(Page.MAP)
                }
            },
            trailing = { ToolButton(Icons.info, "What is this? ${junk.rule.title}", colors.quiet) { isExplained = !isExplained } },
        )
        Line(inset = true)
    }
}

// History

private val dates = DateTimeFormatter.ofPattern("MMM d, yyyy 'at' HH:mm", Locale.ENGLISH).withZone(ZoneId.systemDefault())
fun dateText(date: Instant): String = dates.format(date)

@Composable
fun HistoryScreen(model: Model) {
    var problems by remember { mutableStateOf<List<String>>(emptyList()) }
    var isAsking by remember { mutableStateOf(false) }
    // Installed again, macontrol has no History, but its Trash from before is still there to be emptied.
    if (model.history.isEmpty() && model.trashSize == 0L) return Empty(Icons.history, "Nothing removed yet", "Everything macontrol removes shows up here. Items in the Trash can be put back.")
    LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(start = 14.dp, end = 14.dp, bottom = 18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item("head") {
            Card {
                val isEmpty = model.trashSize == 0L && model.history.none { it.shown == Entry.State.IN_TRASH || it.shown == Entry.State.PARTLY_DELETED }
                if (isEmpty) return@Card Text("macontrol's Trash is empty", color = colors.text, style = Type.heading)
                Text(sizeText(model.trashSize), color = colors.text, style = Type.figure)
                Quiet("in macontrol's Trash. The space comes back when you empty it. The files are in the folder \"macontrol Trash\" on this phone, and stay there if you uninstall macontrol.")
                SideButton(if (model.isEmptying) "Emptying…" else "Empty Trash…", Modifier.padding(top = 12.dp), !model.isEmptying && !model.isUndoing) { isAsking = true }
            }
        }
        if (problems.isNotEmpty()) item("problems") { Problems(problems) }
        items(model.history.groupBy { it.batch }.values.toList(), { it.first().batch }) { batch -> BatchCard(batch, !model.isEmptying && !model.isUndoing) { model.undo(batch) { problems = it } } }
    }
    if (isAsking) AlertDialog(
        { isAsking = false }, containerColor = colors.window, title = { Text("Empty the Trash?", style = Type.heading) },
        text = { Text("Deletes ${sizeText(model.trashSize)} for good. History can't put any of it back.", style = Type.body) },
        dismissButton = { SideButton("Cancel") { isAsking = false } },
        confirmButton = {
            MainButton("Empty Trash", isDanger = true, onClick = onceSeen {
                // Pressed together with Cancel, by a second finger.
                if (!isAsking) return@onceSeen
                isAsking = false
                model.emptyTrash { problems = if (it) emptyList() else listOf("Something in the Trash could not be deleted") }
            })
        },
    )
}

private fun words(entry: Entry, state: Entry.State) = when (state) {
    Entry.State.IN_TRASH -> "In the Trash"
    Entry.State.RESTORED -> "Put back"
    Entry.State.DELETED -> "Deleted permanently"
    Entry.State.PARTLY_DELETED -> "Partly deleted"
    Entry.State.AWAY -> "On a memory card that is not in the phone"
    // Nobody saw what happened: Android ended the app, or someone took it out of the Trash.
    Entry.State.GONE -> if (entry.isPermanent) "Interrupted. Look if it is still where it was" else "No longer in the Trash"
}

/** A card is drawn whole, however long it is. */
private const val SHOWN = 100

@Composable
fun Problems(problems: List<String>) = Card {
    for (problem in problems.take(SHOWN)) Note(problem, Icons.warning, colors.review)
    if (problems.size > SHOWN) Quiet("And ${problems.size - SHOWN} more")
}

@Composable
private fun BatchCard(batch: List<Entry>, canUndo: Boolean, undo: () -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val entries = batch.map { it to it.shown }
    val waiting = entries.filter { it.second == Entry.State.IN_TRASH }
    val first = batch.first()
    val status = when {
        waiting.isNotEmpty() -> "In Trash, frees ${sizeText(waiting.sumOf { it.first.bytes })} when emptied"
        entries.any { it.second == Entry.State.PARTLY_DELETED } -> "Partly deleted. Empty the Trash to finish"
        entries.any { it.second == Entry.State.DELETED } -> "Deleted permanently, ${sizeText(entries.filter { it.second == Entry.State.DELETED }.sumOf { it.first.bytes })}"
        else -> words(first, entries.first().second)
    }
    val isDeleted = entries.any { it.second == Entry.State.DELETED || it.second == Entry.State.PARTLY_DELETED }
    Card(padding = PaddingValues(start = 16.dp, top = 14.dp, end = 10.dp, bottom = 8.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Icon(
                if (waiting.isNotEmpty()) Icons.trash else if (isDeleted) Icons.flame else Icons.putBack, null, Modifier.padding(top = 2.dp).size(24.dp),
                if (waiting.isNotEmpty()) colors.accent else if (isDeleted) colors.dangerText else colors.quiet,
            )
            Column(Modifier.weight(1f)) {
                Text(first.path.fileName.toString() + if (batch.size > 1) " and ${batch.size - 1} more" else "", color = colors.text, style = Type.strong, maxLines = 2, overflow = TextOverflow.MiddleEllipsis)
                Quiet(listOfNotNull(dateText(first.date), first.agent?.let { "Proposed by $it" }, status).joinToString(" · "))
            }
            if (waiting.isNotEmpty()) SideButton("Undo", isEnabled = canUndo, onClick = undo)
        }
        Row(Modifier.clickable { isOpen = !isOpen }.heightIn(min = 44.dp).fillMaxWidth(), Arrangement.spacedBy(6.dp), Alignment.CenterVertically) {
            Icon(if (isOpen) Icons.down else Icons.forward, null, Modifier.size(16.dp), colors.quiet)
            Quiet(countText(batch.size))
        }
        if (isOpen) for ((entry, state) in entries.take(SHOWN)) Column(Modifier.padding(start = 22.dp, bottom = 10.dp)) {
            Text(entry.path.fileName.toString(), color = colors.text, style = Type.body)
            Quiet(entry.path.parent.toString())
            Quiet(sizeText(entry.bytes) + " · " + words(entry, state))
            entry.reason?.let { Quiet("The agent said: $it") }
        }
        if (isOpen && entries.size > SHOWN) Quiet("And ${entries.size - SHOWN} more", Modifier.padding(start = 22.dp, bottom = 10.dp))
    }
}

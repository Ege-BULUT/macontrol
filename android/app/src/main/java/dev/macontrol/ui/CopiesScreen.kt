package dev.macontrol.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import dev.macontrol.Model
import dev.macontrol.core.CopyFinder
import dev.macontrol.core.CopyGroup
import dev.macontrol.core.ScanTree
import dev.macontrol.core.countText
import dev.macontrol.core.sizeText

private val SCOPE = "Compares every byte of files of ${sizeText(CopyFinder.SMALLEST)} and more. Leaves out hidden files, folders with a Git repository, and what apps keep for themselves."

/** Files that are on the phone more than once. Nothing is ticked before the person does it, and one of each always stays. */
@Composable
fun CopiesScreen(model: Model, actions: Actions) = Column(Modifier.fillMaxSize()) {
    Parts(Page.DUPLICATES, actions)
    if (model.tree == null || model.progress != null) return@Column Scrolling { Waiting(model, "Scan first. Then macontrol can compare your files.") }
    val comparing = model.comparing
    if (comparing != null) return@Column Scrolling {
        Column(Modifier.padding(horizontal = 32.dp, vertical = 72.dp), Arrangement.spacedBy(14.dp), Alignment.CenterHorizontally) {
            val (done, of) = comparing
            Text("Comparing files…", color = colors.text, style = Type.heading)
            ShareBar(if (of > 0) done.toDouble() / of else 0.0, height = 6)
            Text(if (of > 0) "${sizeText(done)} of ${sizeText(of)}" else "Sorting them by size", color = colors.quiet, style = Type.number)
            SideButton("Stop") { model.stopComparing() }
        }
    }
    // The other storage may hold a second copy of anything here.
    val scope = SCOPE + if (model.volumes.size > 1) " Compares only what is on ${model.volume?.name}, not one storage with another." else ""
    val copies = model.copies ?: return@Column Scrolling { Empty(Icons.copies, "Find files you have twice", scope, "Compare Files") { model.findCopies() } }
    val tree = copies.tree
    val unread = if (copies.unread == 0) "" else " ${countText(copies.unread, "file")} could not be read."
    if (copies.groups.isEmpty()) return@Column Scrolling {
        Empty(if (copies.unread == 0) Icons.check else Icons.copies, "No copies found", "$scope$unread", "Compare Again") { model.findCopies() }
    }
    LazyColumn(Modifier.weight(1f)) {
        item("head") {
            Column(Modifier.fillMaxWidth().padding(horizontal = EDGE).padding(top = 14.dp)) {
                Text("${sizeText(copies.extra)} in copies", color = colors.text, style = Type.heading)
                Quiet("${if (copies.groups.size == 1) "1 file has" else "${copies.groups.size} files have"} exact copies. One of each always stays.$unread")
                Quiet("An app that looks for its file in its own folder, such as a chat, a game or a music player, can no longer find it when that is the copy that goes.", Modifier.padding(top = 4.dp))
                val isAll = model.tickedCopies == copies.suggested
                LinkButton(if (isAll) "Deselect All" else "Select All Copies", Modifier.align(Alignment.End)) { model.tickedCopies = if (isAll) emptySet() else copies.suggested }
            }
            Line()
        }
        for (group in copies.groups) {
            item(group.files.first()) { SectionTitle("${group.files.size} copies", "${sizeText(group.size)} each") }
            items(group.files, { "file $it" }) { CopyRow(model, tree, group, it, actions) }
        }
    }
    Line()
    Row(Modifier.fillMaxWidth().padding(horizontal = EDGE, vertical = 10.dp), Arrangement.spacedBy(12.dp), Alignment.CenterVertically) {
        val ticked = model.tickedCopies
        Column(Modifier.weight(1f)) {
            Text(if (ticked.isEmpty()) "Nothing selected" else "${ticked.size} selected, ${sizeText(ticked.sumOf(tree::size))}", color = colors.text, style = Type.strong)
            Quiet(if (model.isHardcore) "They skip the Trash." else "They go to the Trash first.")
        }
        MainButton("Review…", isEnabled = ticked.isNotEmpty(), isDanger = model.isHardcore) { model.show(model.removalOfCopies()) }
    }
}

@Composable
private fun CopyRow(model: Model, tree: ScanTree, group: CopyGroup, node: Int, actions: Actions) {
    val isTicked = node in model.tickedCopies
    val canTick = group.canTick(node, model.tickedCopies)
    val path = tree.filePath(node)
    Column {
        ItemRow(
            tree.name(node), tree.filePath(tree.parent(node)).removePrefix(tree.rootPath).ifEmpty { "/" }, -1,
            Modifier.toggleable(isTicked, canTick, Role.Checkbox) { model.tickedCopies = if (it) model.tickedCopies + node else model.tickedCopies - node },
            leading = { CheckMark(isTicked, canTick) },
            notes = { if (!canTick) Note("Stays: it is the last one", Icons.lock, colors.safe) else if (node == group.files.first()) Quiet("Suggested to keep") },
            // Android's installer ends without a word when an app that may not install others hands it one.
            trailing = { if (!path.endsWith(".apk", ignoreCase = true)) ToolButton(Icons.forward, "Open ${tree.name(node)}", colors.quiet) { actions.view(path) } },
            // The path is what tells two copies apart.
            isSentence = true,
        )
        Line(inset = true)
    }
}

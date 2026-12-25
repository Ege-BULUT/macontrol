package dev.macontrol.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.SheetValue
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.macontrol.Model
import dev.macontrol.Removal
import dev.macontrol.core.countText
import dev.macontrol.core.sizeText
import dev.macontrol.safety.Outcome.State
import dev.macontrol.safety.Report

/** The question before anything is removed, and the answer after it: the same sheet for Disk Map, Clean, Uninstall and Agent. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun RemovalSheet(model: Model, removal: Removal) {
    val sheet = rememberModalBottomSheetState(skipPartiallyExpanded = true, confirmValueChange = { it != SheetValue.Hidden || !removal.isWorking })
    ModalBottomSheet({ model.show(null) }, sheetState = sheet, containerColor = colors.window) {
        // Not on its way out: the work would go on behind a sheet that nobody sees.
        SheetBody(model, removal) { if (sheet.targetValue == SheetValue.Expanded) model.confirm(removal) }
    }
}

@Composable
private fun SheetBody(model: Model, removal: Removal, confirm: () -> Unit) {
    val report = removal.report
    val list = rememberLazyListState()
    // What happened stands at the top.
    LaunchedEffect(report != null) { list.scrollToItem(0) }
    Column(Modifier.fillMaxWidth().padding(bottom = 16.dp)) {
        // The question moves with the list: in a low window it would leave no room to see what goes.
        LazyColumn(Modifier.weight(1f, fill = false), list) {
            item("question") {
                Row(Modifier.padding(horizontal = EDGE).padding(bottom = 14.dp), Arrangement.spacedBy(14.dp)) {
                    val isFine = report != null && report.finished.size == removal.items.size
                    Icon(
                        if (report == null) (if (removal.isPermanent) Icons.flameOn else Icons.trash) else if (isFine) Icons.check else Icons.warning, null, Modifier.padding(top = 2.dp).size(28.dp),
                        if (report == null) (if (removal.isPermanent) colors.dangerText else colors.accent) else if (isFine) colors.safe else colors.review,
                    )
                    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text(if (report == null) question(removal) else answer(removal, report), color = colors.text, style = Type.heading)
                        Text(if (report == null) promise(removal) else result(removal, report), color = colors.quiet, style = Type.body)
                    }
                }
                Line()
            }
            itemsIndexed(removal.items) { index, item ->
                val outcome = report?.outcomes?.get(index)
                ItemRow(
                    item.path.fileName.toString(), item.path.parent.toString(), item.bytes, leading = { Icon(if (item.stamp.isFolder) Icons.folder else Icons.file, null, Modifier.size(24.dp), colors.quiet) },
                    notes = {
                        when (outcome?.state) {
                            null -> {
                                item.reason?.let { Quiet("The agent says: $it") }
                                item.copy?.let { Quiet("Stays: $it") }
                            }
                            State.TRASHED -> Note("Moved to the Trash", Icons.check, colors.safe)
                            State.DELETED -> Note("Deleted permanently", Icons.check, colors.dangerText)
                            State.PARTLY_DELETED -> Note(outcome.message.orEmpty(), Icons.warning, colors.review)
                            State.NOT_MOVED -> Note("Not moved: ${outcome.message}", Icons.warning, colors.review)
                        }
                    },
                    // Two copies often differ in the middle of their paths only.
                    isSentence = item.copy != null,
                )
                Line(inset = true)
            }
        }
        Row(Modifier.fillMaxWidth().padding(horizontal = EDGE).padding(top = 14.dp), Arrangement.spacedBy(10.dp), Alignment.CenterVertically) {
            if (report != null) return@Row MainButton("Done", Modifier.weight(1f), onClick = onceSeen { model.show(null) })
            if (removal.isWorking) {
                CircularProgressIndicator(Modifier.size(24.dp), strokeWidth = 3.dp)
                val all = removal.items.size
                Text((if (removal.isPermanent) "Deleting…" else "Moving…") + if (all > 1) " ${minOf(removal.done + 1, all)} of $all" else "", Modifier.weight(1f), colors.text, style = Type.body)
                var isStopped by remember { mutableStateOf(false) }
                return@Row SideButton(if (isStopped) "Stopping…" else "Stop", isEnabled = !isStopped, onClick = onceSeen { isStopped = true; removal.isStopped = true })
            }
            SideButton("Cancel", Modifier.weight(1f)) { model.show(null) }
            MainButton(if (removal.isPermanent) "Delete Permanently" else "Move to Trash", Modifier.weight(1.4f), isDanger = removal.isPermanent, onClick = onceSeen(confirm))
        }
    }
}

private fun question(removal: Removal) = countText(removal.items.size).let { if (removal.isPermanent) "Delete $it permanently?" else "Move $it to the Trash?" }

private fun promise(removal: Removal) = sizeText(removal.bytes).let {
    val they = if (removal.items.size == 1) "It skips" else "They skip"
    if (removal.isPermanent) "$they the Trash and can't be put back. Frees up to $it." else "Frees $it once you empty the Trash. Until then, History can put everything back."
}

private fun answer(removal: Removal, report: Report): String {
    // What could not go back to its place is in the Trash all the same.
    val moved = if (removal.isPermanent) report.finished.size else report.moved.size
    val all = removal.items.size
    val verb = if (removal.isPermanent) "Deleted" else "Moved"
    val end = if (removal.isPermanent) " permanently" else " to the Trash"
    return if (moved == 0) "Nothing was ${verb.lowercase()}" else if (moved == all) "$verb ${countText(all)}$end" else "$verb $moved of ${countText(all)}$end"
}

private fun result(removal: Removal, report: Report) = when {
    report.moved.isEmpty() -> "macontrol changed nothing."
    removal.isPermanent && report.moved.size > report.finished.size -> "Part of it could not be deleted and is in the Trash now. Freed ${sizeText(removal.freed)}."
    removal.isPermanent -> "Freed ${sizeText(removal.freed)}. This can't be undone."
    else -> "The space comes back when you empty the Trash. Until then, History can put everything back."
}

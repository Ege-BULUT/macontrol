package dev.macontrol.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import dev.macontrol.Model
import dev.macontrol.core.sizeText
import java.time.Instant

/** Only there when there is a newer macontrol. */
@Composable
fun UpdateCard(model: Model, actions: Actions) {
    val updates = model.updates
    val update = updates.available ?: return
    Card {
        Text("macontrol ${update.version} is out", color = colors.text, style = Type.heading)
        val progress = updates.progress
        if (progress != null) {
            Quiet("Downloading ${sizeText(update.size)}", Modifier.padding(top = 4.dp, bottom = 12.dp))
            ShareBar(progress.toDouble(), height = 8)
        } else {
            Quiet("You have ${updates.current}. Android asks you before it installs, and closes macontrol to do it.", Modifier.padding(top = 4.dp))
            updates.problem?.let { Note(it, Icons.warning, colors.review, Modifier.padding(top = 8.dp)) }
            Row(Modifier.padding(top = 14.dp), Arrangement.spacedBy(10.dp), Alignment.CenterVertically) {
                // Android ends the app for it, so nothing may be on the move.
                MainButton("Update", isEnabled = !model.isMoving) { updates.install() }
                LinkButton("What's new") { actions.browse(update.page) }
            }
        }
    }
}

/** The one thing the app asks the internet, and its switch. */
@Composable
fun UpdateSettings(model: Model) {
    val updates = model.updates
    Card {
        Text("Updates", color = colors.text, style = Type.heading)
        if (!updates.canCheck) return@Card Quiet("This build is no release, so it does not look for one.", Modifier.padding(top = 4.dp))
        Row(
            Modifier.fillMaxWidth().heightIn(min = 48.dp).toggleable(updates.isOn, role = Role.Checkbox, onValueChange = updates::turn),
            Arrangement.spacedBy(12.dp), Alignment.CenterVertically,
        ) {
            CheckMark(updates.isOn)
            Text("Look for a new version when macontrol opens", color = colors.text, style = Type.body)
        }
        Quiet("Reads the list of releases on GitHub. Nothing about you or this phone is sent.")
        Row(Modifier.padding(top = 8.dp), Arrangement.spacedBy(10.dp), Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                val problem = updates.problem
                when {
                    updates.isChecking -> Quiet("Looking…")
                    problem != null -> Quiet(problem)
                    updates.available != null -> Quiet("macontrol ${updates.available?.version} is out, this is ${updates.current}")
                    updates.checkedAt > 0 -> Quiet("macontrol ${updates.current} was the newest on ${dateText(Instant.ofEpochMilli(updates.checkedAt))}")
                    else -> Quiet("This is macontrol ${updates.current}")
                }
            }
            SideButton("Look now", isEnabled = !updates.isChecking && updates.progress == null) { updates.check() }
        }
    }
}

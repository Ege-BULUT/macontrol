package dev.macontrol.ui

import android.os.Build
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import dev.macontrol.Model
import dev.macontrol.apps.PreinstalledApps
import dev.macontrol.apps.Starter
import dev.macontrol.apps.memory
import dev.macontrol.core.countText
import dev.macontrol.core.sizeText
import kotlinx.coroutines.delay

/** Where Android has the switch, in its own words. */
private val LIMIT = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) "With background usage turned off, under battery usage," else "With its battery use set to Restricted,"

private fun words(state: Starter.State) = when (state) {
    Starter.State.STARTS -> "Starts with the phone"
    Starter.State.STOPPED -> "Stopped until you open it"
    Starter.State.LIMITED -> "May start with the phone, background use is off"
}

/** The apps that start with the phone. No app may switch that for another one, so this leads to the page where the person can. */
@Composable
fun StartupScreen(model: Model, actions: Actions) = Column(Modifier.fillMaxSize()) {
    Parts(Page.STARTUP, actions)
    val all = model.starters ?: return@Column
    val own = all.filter { !it.isSystem }
    val (starting, held) = own.partition { it.state == Starter.State.STARTS }
    LazyColumn(Modifier.weight(1f)) {
        item("head") {
            Column(Modifier.padding(horizontal = EDGE, vertical = 14.dp)) {
                Text(if (starting.isEmpty()) (if (held.any { it.state == Starter.State.LIMITED }) "Your apps are all held back" else "None of your apps asks to start with the phone") else "${countText(starting.size, "app")} of yours ${if (starting.size == 1) "starts" else "start"} with the phone", color = colors.text, style = Type.heading)
                Quiet("Android lets only you change this. Pick an app to see how. Some phone makers hold apps back on their own, which macontrol can't see.")
            }
        }
        for ((title, section) in listOf("Your apps" to starting, "Held back" to held, "Came with the phone" to all.filter { it.isSystem })) if (section.isNotEmpty()) {
            item(title) { SectionTitle(title, countText(section.size, "app")); Line() }
            items(section, { it.id }) { app ->
                AppLine(model, app.id, app.name, if (app.isSystem && app.state == Starter.State.STARTS) PreinstalledApps.note(app.id)?.what ?: app.id else words(app.state)) {
                    // Installed after the scan, it has no page here yet.
                    if (model.installed?.none { it.id == app.id } == true) actions.showInfo(app.id) else actions.showApp(app.id)
                }
            }
        }
    }
}

@Composable
private fun AppLine(model: Model, id: String, name: String, detail: String, open: () -> Unit) = Column {
    ItemRow(name, detail, -1, isSentence = true, onClick = open, leading = { AppIcon(model, id, 40) }, trailing = { Icon(Icons.forward, null, Modifier.size(16.dp), colors.quiet) })
    Line(inset = true)
}

/** On an app's own page: whether it starts with the phone, and how to change that. */
@Composable
fun StartupCard(app: Starter, actions: Actions) = Card(Modifier.padding(horizontal = 12.dp)) {
    Text(words(app.state), color = colors.text, style = Type.heading)
    Quiet(
        when (app.state) {
            Starter.State.STOPPED -> "Android does not start it with the phone until you open it again. Until then it gets no messages, and its alarms and reminders stay silent."
            Starter.State.LIMITED -> "Android may still start it, but lets it do little until you open it. Force stop on Android's page keeps it from starting at all until then, and its alarms and reminders stay silent."
            Starter.State.STARTS -> "Android's page for it has two ways to hold it back. Force stop keeps it from starting until you next open it, and until then its alarms and reminders stay silent. " +
                "$LIMIT it may still start but can do little until you open it. Either way its messages may come late, or only when you open it."
        },
        Modifier.padding(top = 6.dp),
    )
    if (app.state != Starter.State.STOPPED) SideButton("Open App Info…", Modifier.padding(top = 12.dp)) { actions.showInfo(app.id) }
}

/** How much memory is free, and what the person can do about it. No "boost" button: Android fills memory on purpose, and lets no app close another. */
@Composable
fun MemoryScreen(model: Model, actions: Actions) = Column(Modifier.fillMaxSize()) {
    Parts(Page.MEMORY, actions)
    val owner = LocalLifecycleOwner.current
    // Not while the app is out of sight.
    val memory by produceState(model.apps.memory(), owner) { owner.repeatOnLifecycle(Lifecycle.State.STARTED) { while (true) { value = model.apps.memory(); delay(2000) } } }
    LazyColumn(Modifier.weight(1f)) {
        item("head") {
            Card(Modifier.padding(horizontal = 12.dp, vertical = 14.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(9.dp)) {
                    Text(sizeText(memory.available), Modifier.alignByBaseline(), colors.text, style = Type.figure)
                    Text("available of ${sizeText(memory.total)}", Modifier.alignByBaseline(), colors.quiet, style = Type.body)
                }
                ShareBar(1 - memory.available.toDouble() / memory.total, Modifier.padding(vertical = 10.dp), if (memory.isLow) colors.danger else colors.accent, 12)
                if (memory.isLow) Note("This phone is short of memory. Stopping a big app helps.", Icons.warning, colors.review)
                else Quiet("This phone has the memory it needs, so stopping apps won't make it faster now. Android keeps them in memory to open them quickly, and closes them by itself when it needs room.")
            }
        }
        val recent = model.recent
        item("title") {
            Column {
                SectionTitle("Opened in the last day", recent?.let { countText(it.size, "app") })
                Quiet(
                    "Android tells no app how much memory another one holds, and macontrol closes none. You can: Force stop on Android's page ends an app. Until you open it again it gets no messages, and its alarms and reminders stay silent.",
                    Modifier.padding(horizontal = EDGE).padding(bottom = 12.dp),
                )
                if (!model.canReadUsage) SideButton("Allow Usage Access…", Modifier.padding(horizontal = EDGE)) { actions.askForUsage() } else Line()
            }
        }
        if (recent?.isEmpty() == true) item("none") { Quiet("None that could be stopped.", Modifier.padding(horizontal = EDGE, vertical = 16.dp)) }
        items(recent.orEmpty(), { it.id }) { app ->
            val minutes = ((System.currentTimeMillis() - app.used) / 60_000).toInt()
            AppLine(model, app.id, app.name, if (minutes < 2) "Used just now" else if (minutes < 60) "Used $minutes minutes ago" else "Used ${countText(minutes / 60, "hour")} ago") { actions.showInfo(app.id) }
        }
    }
}

package dev.macontrol.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.NavigationRailItemDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.dp
import dev.macontrol.MainActivity
import dev.macontrol.Model
import dev.macontrol.agent.Plan
import dev.macontrol.map.MapStyle

/** `part` is its name among the pages that share a tab. */
enum class Page(val title: String, val part: String = title) {
    OVERVIEW("Overview"), MAP("Disk Map"), CLEAN("Clean", "Junk"), DUPLICATES("Clean", "Duplicates"), UNINSTALL("Apps", "Uninstall"), DEBLOAT("Apps", "Debloat"), STARTUP("Apps", "Startup"),
    MEMORY("Apps", "Memory"), HISTORY("History"), AGENT("Agent"),
}

private enum class Tab(val title: String, val icon: ImageVector, val pages: Set<Page>) {
    OVERVIEW("Overview", Icons.storage, setOf(Page.OVERVIEW, Page.AGENT)), MAP("Disk Map", Icons.map, setOf(Page.MAP)), CLEAN("Clean", Icons.clean, setOf(Page.CLEAN, Page.DUPLICATES)),
    APPS("Apps", Icons.apps, setOf(Page.UNINSTALL, Page.DEBLOAT, Page.STARTUP, Page.MEMORY)), HISTORY("History", Icons.history, setOf(Page.HISTORY)),
}

/** The pages of one tab, side by side above each of them. */
@Composable
fun Parts(page: Page, actions: Actions) = Choice(Tab.entries.first { page in it.pages }.pages.toList(), page, { it.part }, Modifier.padding(horizontal = EDGE), actions.go)

/** What the screens can ask for besides changing the model. */
class Actions(private val model: Model, private val activity: MainActivity, val go: (Page) -> Unit, val showApp: (String?) -> Unit) {
    fun view(path: String) = activity.view(path)
    fun askForUsage() = activity.askForUsage()
    fun clearCaches() = activity.clearCaches()
    fun showInfo(id: String) = activity.showInfo(id)
    fun browse(address: String) = activity.browse(address)
    /** `then` runs only when the app is really gone. */
    fun uninstall(id: String, then: () -> Unit) = activity.uninstall(id) { if (!activity.isInstalled(id)) { then(); showApp(null); model.scan() } }
}

@Composable
fun Root(model: Model, activity: MainActivity) = MacontrolTheme {
    var page by rememberSaveable { mutableStateOf(Page.OVERVIEW) }
    var app by rememberSaveable { mutableStateOf<String?>(null) }
    var isAsking by remember { mutableStateOf(false) }
    val settings = remember { activity.getSharedPreferences("view", 0) }
    // A new scan numbers its files anew, so nothing the map knew of the last one may stay.
    val map = remember(model.tree) { MapState(MapStyle.entries.getOrElse(settings.getInt("map", 0)) { MapStyle.SUNBURST }) }
    LaunchedEffect(map.style) { settings.edit().putInt("map", map.style.ordinal).apply() }
    // Reading many large files takes minutes, and a phone that falls asleep over it stops the app.
    val view = LocalView.current
    val isBusy = model.comparing != null || model.isEmptying || model.removal?.isWorking == true
    SideEffect { view.keepScreenOn = isBusy }
    val actions = remember { Actions(model, activity, { page = it; app = null }, { id -> app = id; if (id != null && page !in Tab.APPS.pages) page = Page.UNINSTALL }) }

    BoxWithConstraints(Modifier.fillMaxSize().background(colors.window)) {
        if (!model.canReadFiles) return@BoxWithConstraints Welcome(model, activity)
        BackHandler(page != Page.OVERVIEW || app != null) { if (app != null) app = null else page = Page.OVERVIEW }
        // Held sideways, a phone has no height to give away: the tabs go to the side.
        val isWide = maxWidth > maxHeight
        val choose = { tab: Tab -> app = null; page = tab.pages.first() }
        Row(Modifier.fillMaxSize()) {
            if (isWide) NavigationRail(containerColor = colors.bar) {
                Column(Modifier.fillMaxHeight().verticalScroll(rememberScrollState()), Arrangement.spacedBy(4.dp, Alignment.CenterVertically)) {
                    for (tab in Tab.entries) NavigationRailItem(
                        page in tab.pages, { choose(tab) }, icon = { TabIcon(tab, model) }, label = { TabName(tab) },
                        colors = NavigationRailItemDefaults.colors(
                            selectedIconColor = colors.link, selectedTextColor = colors.link, indicatorColor = colors.accent.copy(alpha = 0.14f), unselectedIconColor = colors.quiet, unselectedTextColor = colors.quiet,
                        ),
                    )
                }
            }
            Column(Modifier.weight(1f)) {
                val sides = if (isWide) WindowInsetsSides.Vertical + WindowInsetsSides.End else WindowInsetsSides.Top + WindowInsetsSides.Horizontal
                Column(Modifier.weight(1f).windowInsetsPadding(WindowInsets.safeDrawing.only(sides))) {
                    // Startup and Memory show nothing from the scan. A new one would only take the list of copies away.
                    val again = if (page == Page.STARTUP || page == Page.MEMORY) model::refresh else model::scan
                    TopBar(model, if (app != null) "App" else page.title, again, if (app != null) ({ app = null }) else if (page == Page.AGENT) ({ page = Page.OVERVIEW }) else null) { isAsking = true }
                    if (model.isHardcore) HardcoreBanner { model.isHardcore = false }
                    Box(Modifier.weight(1f)) {
                        val id = app
                        if (id != null) AppScreen(model, id, actions) else when (page) {
                            Page.OVERVIEW -> OverviewScreen(model, map, actions)
                            Page.MAP -> MapScreen(model, map, actions, isWide)
                            Page.CLEAN -> CleanScreen(model, map, actions)
                            Page.DUPLICATES -> CopiesScreen(model, actions)
                            Page.STARTUP -> StartupScreen(model, actions)
                            Page.MEMORY -> MemoryScreen(model, actions)
                            Page.UNINSTALL, Page.DEBLOAT -> AppsScreen(model, page == Page.DEBLOAT, actions)
                            Page.HISTORY -> HistoryScreen(model)
                            Page.AGENT -> AgentScreen(model)
                        }
                    }
                }
                if (!isWide) NavigationBar(containerColor = colors.bar) {
                    for (tab in Tab.entries) NavigationBarItem(
                        page in tab.pages, { choose(tab) }, icon = { TabIcon(tab, model) }, label = { TabName(tab) },
                        colors = NavigationBarItemDefaults.colors(
                            selectedIconColor = colors.link, selectedTextColor = colors.link, indicatorColor = colors.accent.copy(alpha = 0.14f), unselectedIconColor = colors.quiet, unselectedTextColor = colors.quiet,
                        ),
                    )
                }
            }
        }
        model.removal?.let { RemovalSheet(model, it) }
        if (isAsking) HardcoreQuestion({ isAsking = false }) { if (isAsking) model.isHardcore = true; isAsking = false }
    }
}

@Composable
private fun TabIcon(tab: Tab, model: Model) =
    BadgedBox({ if (tab == Tab.OVERVIEW && model.plan?.state == Plan.State.WAITING) Badge(Modifier.semantics { contentDescription = "A plan is waiting" }) }) { Icon(tab.icon, null) }

/** Five names side by side have no room to grow with the largest text sizes. */
@Composable
private fun TabName(tab: Tab) = Text(tab.title, fontSize = with(LocalDensity.current) { (12.dp * fontScale.coerceAtMost(1.1f)).toSp() }, maxLines = 1, softWrap = false)

@Composable
private fun TopBar(model: Model, title: String, again: () -> Unit, back: (() -> Unit)?, ask: () -> Unit) = Row(
    Modifier.fillMaxWidth().padding(start = if (back != null) 4.dp else EDGE, end = 4.dp).heightIn(min = 60.dp), verticalAlignment = Alignment.CenterVertically,
) {
    if (back != null) ToolButton(Icons.back, "Back", onClick = back)
    Text(title, Modifier.weight(1f).semantics { heading() }, colors.text, style = Type.title)
    ToolButton(Icons.again, "Scan again", isEnabled = model.progress == null, onClick = again)
    Box(Modifier.semantics { stateDescription = if (model.isHardcore) "On, deletions are permanent" else "Off, deletions go to the Trash" }) {
        ToolButton(if (model.isHardcore) Icons.flameOn else Icons.flame, "Hardcore mode", if (model.isHardcore) colors.dangerText else colors.quiet) { if (model.isHardcore) model.isHardcore = false else ask() }
    }
}

@Composable
private fun HardcoreBanner(turnOff: () -> Unit) = Row(Modifier.fillMaxWidth().background(colors.dangerWash).padding(start = EDGE, end = 6.dp), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) {
    Icon(Icons.flameOn, null, Modifier.size(18.dp), colors.dangerText)
    Text("Hardcore mode is on: removals are permanent.", Modifier.weight(1f), colors.dangerText, style = Type.small)
    LinkButton("Turn Off", onClick = turnOff)
}

@Composable
private fun HardcoreQuestion(cancel: () -> Unit, turnOn: () -> Unit) = AlertDialog(
    cancel, containerColor = colors.window, icon = { Icon(Icons.flameOn, null, Modifier.size(32.dp), colors.dangerText) }, title = { Text("Turn on hardcore mode?", style = Type.heading) },
    text = {
        Column(Modifier.verticalScroll(rememberScrollState()), Arrangement.spacedBy(10.dp)) {
            Text("macontrol will delete permanently instead of moving to the Trash.", color = colors.text, style = Type.body)
            for (line in listOf(
                "Nothing goes to the Trash, and History can't put anything back.", "It stays on for Clean, Duplicates, Uninstall and Disk Map until you turn it off or macontrol closes. An agent's plans still go to the Trash.",
                "macontrol still never deletes the phone's own folders (DCIM, Download, Android…) or anything that changed since the scan. Files you pick inside them are deleted for good.",
            )) Text("•  $line", color = colors.quiet, style = Type.body)
            Text("Back up your photos first. A mistake here can't be fixed from inside macontrol.", color = colors.text, style = Type.strong)
        }
    },
    dismissButton = { SideButton("Cancel", onClick = cancel) }, confirmButton = { MainButton("Turn On", isDanger = true, onClick = onceSeen(turnOn)) },
)

/** The first screen until the app may see the phone's files. */
@Composable
private fun Welcome(model: Model, activity: MainActivity) = Column(
    Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing).verticalScroll(rememberScrollState()).padding(horizontal = 22.dp, vertical = 28.dp), Arrangement.spacedBy(18.dp),
) {
    Text("macontrol", color = colors.link, style = Type.heading)
    Text("See what fills your phone, and take it back.", color = colors.text, style = Type.title)
    Text("macontrol has no internet permission, so nothing it reads can leave this phone.", color = colors.quiet, style = Type.body)
    Card {
        Text("Files", color = colors.text, style = Type.heading)
        Quiet("Needed. Lets macontrol measure your folders, and move what you choose to its Trash.", Modifier.padding(vertical = 6.dp))
        MainButton("Allow File Access…") { activity.askForFiles() }
    }
    Card {
        Text("App sizes", color = colors.text, style = Type.heading)
        Quiet("Optional. Android calls this usage access. It tells macontrol how much each app takes up and when you last opened it.", Modifier.padding(vertical = 6.dp))
        if (model.canReadUsage) Note("Allowed", Icons.check, colors.safe) else SideButton("Allow Usage Access…") { activity.askForUsage() }
    }
}

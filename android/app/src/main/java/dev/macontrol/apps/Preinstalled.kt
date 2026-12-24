package dev.macontrol.apps

/** What is known about apps that phones come with. Anything that is not listed says so on screen. */
class Preinstalled(val id: String, val what: String, val isNeeded: Boolean = false)

object PreinstalledApps {
    private val list = listOf(
        // Makers of phones are paid to include these.
        Preinstalled("com.facebook.katana", "The Facebook app."),
        Preinstalled("com.facebook.appmanager", "Updates Facebook's apps outside the Play Store. Does nothing for you if you don't use them."),
        Preinstalled("com.facebook.services", "Runs in the background for Facebook's apps."),
        Preinstalled("com.facebook.system", "Installs Facebook's apps. Nothing else needs it."),
        Preinstalled("com.netflix.partner.activation", "Tells Netflix that this phone came with it. Netflix works without it."),
        Preinstalled("com.netflix.mediaclient", "The Netflix app."),
        Preinstalled("com.microsoft.skydrive", "OneDrive. On Samsung phones the gallery can back up to it."),
        Preinstalled("com.microsoft.appmanager", "Link to Windows: shows this phone on a PC."),
        Preinstalled("com.linkedin.android", "The LinkedIn app."),
        Preinstalled("com.booking", "The Booking.com app."),
        Preinstalled("com.amazon.appmanager", "Installs Amazon's apps."),
        // Google
        Preinstalled("com.google.android.youtube", "YouTube. The website works in a browser."),
        Preinstalled("com.google.android.apps.youtube.music", "YouTube Music."),
        Preinstalled("com.google.android.videos", "Google TV: rented films."),
        Preinstalled("com.google.android.apps.tachyon", "Google Meet: video calls."),
        Preinstalled("com.google.android.apps.docs", "Google Drive. Other Google apps open files through it."),
        Preinstalled("com.google.android.apps.photos", "Google Photos. On some phones it is the only gallery."),
        Preinstalled("com.google.android.apps.maps", "Google Maps. Apps that show a map use Play services, not this."),
        Preinstalled("com.google.android.apps.magazines", "Google News."),
        Preinstalled("com.google.android.apps.subscriptions.red", "Google One: storage subscriptions."),
        Preinstalled("com.google.android.apps.wellbeing", "Digital Wellbeing: screen time and bedtime mode. The settings page for them goes too."),
        Preinstalled("com.google.android.feedback", "Sends problem reports to app developers."),
        Preinstalled("com.google.android.gm", "Gmail."),
        Preinstalled("com.google.android.calendar", "Google Calendar."),
        Preinstalled("com.google.android.googlequicksearchbox", "The Google app: search, Assistant and the page beside the home screen."),
        Preinstalled("com.google.android.projection.gearhead", "Android Auto: this phone on a car's screen."),
        Preinstalled("com.google.android.marvin.talkback", "TalkBack: reads the screen aloud. Keep it if anyone who uses this phone can't see the screen."),
        Preinstalled("com.android.chrome", "Chrome. Install another browser first."),
        Preinstalled("com.google.android.printservice.recommendation", "Suggests an app for your printer."),
        // Samsung
        Preinstalled("com.samsung.android.bixby.agent", "Bixby, Samsung's assistant."),
        Preinstalled("com.samsung.android.app.spage", "Samsung Free: the page beside the home screen."),
        Preinstalled("com.samsung.android.game.gamehome", "Game Launcher. Games start without it."),
        Preinstalled("com.samsung.android.arzone", "AR Zone: AR emoji and doodles."),
        Preinstalled("com.samsung.android.tvplus", "Samsung TV Plus: free channels."),
        Preinstalled("com.sec.android.app.sbrowser", "Samsung Internet. Install another browser first."),
        Preinstalled("com.samsung.android.kidsinstaller", "Installs Samsung Kids."),
        // Xiaomi
        Preinstalled("com.miui.analytics", "Sends usage data to Xiaomi."),
        Preinstalled("com.miui.msa.global", "Shows ads in Xiaomi's apps."),
        Preinstalled("com.mi.globalbrowser", "Mi Browser. Install another browser first."),
        Preinstalled("com.miui.videoplayer", "Mi Video."),
        // What a phone does not work without.
        Preinstalled("com.android.systemui", "The status bar, the lock screen and the navigation.", isNeeded = true),
        Preinstalled("com.android.settings", "The Settings app.", isNeeded = true),
        Preinstalled("com.android.vending", "The Play Store: installs and updates your apps.", isNeeded = true),
        Preinstalled("com.google.android.gms", "Play services: most apps need it.", isNeeded = true),
        Preinstalled("com.google.android.gsf", "Your Google account on this phone.", isNeeded = true),
        Preinstalled("com.google.android.webview", "Shows web pages inside apps.", isNeeded = true),
        Preinstalled("com.google.android.packageinstaller", "Installs and removes apps.", isNeeded = true),
        Preinstalled("com.google.android.permissioncontroller", "Asks you what an app may do.", isNeeded = true),
        Preinstalled("com.google.android.documentsui", "Files: apps ask you for a file through it.", isNeeded = true),
        Preinstalled("com.android.documentsui", "Files: apps ask you for a file through it.", isNeeded = true),
        Preinstalled("com.google.android.dialer", "Phone: makes and answers calls.", isNeeded = true),
        Preinstalled("com.samsung.android.dialer", "Phone: makes and answers calls.", isNeeded = true),
        Preinstalled("com.android.dialer", "Phone: makes and answers calls.", isNeeded = true),
        Preinstalled("com.google.android.contacts", "Contacts.", isNeeded = true),
        Preinstalled("com.google.android.apps.messaging", "Messages: SMS, and the codes your bank sends.", isNeeded = true),
        Preinstalled("com.samsung.android.messaging", "Messages: SMS, and the codes your bank sends.", isNeeded = true),
        Preinstalled("com.google.android.inputmethod.latin", "Gboard, the keyboard.", isNeeded = true),
        Preinstalled("com.sec.android.app.launcher", "The home screen.", isNeeded = true),
        Preinstalled("com.google.android.apps.nexuslauncher", "The home screen.", isNeeded = true),
        Preinstalled("com.miui.home", "The home screen.", isNeeded = true),
    ).associateBy { it.id }

    fun note(id: String) = list[id]

    /** Listed on screen: known ones, and any with a screen of its own. */
    fun shown(apps: List<App>) = apps.filter { it.isSystem && (it.hasScreen || it.id in list || !it.isEnabled) }

    /** For a computer connected over USB: takes the app away from this user. The phone's system copy stays, so it can come back. */
    fun removeCommand(id: String) = "adb shell pm uninstall --user 0 $id"
    fun restoreCommand(id: String) = "adb shell cmd package install-existing $id"
}

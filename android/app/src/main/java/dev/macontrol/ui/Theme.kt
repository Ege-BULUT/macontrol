package dev.macontrol.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.addPathNodes
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** The Mac app's colours. Text colours have a contrast of at least 4.5 on the backgrounds they are used on. */
class Colors(
    val isDark: Boolean, val window: Color, val bar: Color, val card: Color, val line: Color, val field: Color, val text: Color, val quiet: Color, val accent: Color, val link: Color,
    val safe: Color, val review: Color, val danger: Color, val dangerText: Color,
) {
    val dangerWash get() = danger.copy(alpha = 0.10f)
}

private val light = Colors(
    false, window = Color.White, bar = Color(0xFFF3F3F4), card = Color(0xFFF7F7F8), line = Color(0xFFE3E3E6), field = Color(0xFFECECEE), text = Color(0xFF1C1C1E), quiet = Color(0xFF66666B),
    accent = Color(0xFF0A6CE0), link = Color(0xFF0A62CC), safe = Color(0xFF1A7431), review = Color(0xFFA04500), danger = Color(0xFFD6302B), dangerText = Color(0xFFB3261E),
)
private val dark = Colors(
    true, window = Color(0xFF1E1E20), bar = Color(0xFF28282A), card = Color(0xFF29292B), line = Color(0xFF3C3C3F), field = Color(0xFF38383B), text = Color(0xFFF2F2F4), quiet = Color(0xFFA6A6AC),
    accent = Color(0xFF1F7BEB), link = Color(0xFF66B0FF), safe = Color(0xFF6BD488), review = Color(0xFFFFB168), danger = Color(0xFFD63A34), dangerText = Color(0xFFFF7A73),
)

val LocalColors = staticCompositionLocalOf { light }
val colors: Colors @Composable get() = LocalColors.current

/** One set of sizes for the whole app. */
object Type {
    val title = TextStyle(fontSize = 26.sp, lineHeight = 32.sp, fontWeight = FontWeight.Bold)
    val figure = TextStyle(fontSize = 34.sp, lineHeight = 40.sp, fontWeight = FontWeight.Bold, fontFeatureSettings = "tnum")
    val heading = TextStyle(fontSize = 17.sp, lineHeight = 23.sp, fontWeight = FontWeight.SemiBold)
    val body = TextStyle(fontSize = 15.sp, lineHeight = 21.sp)
    val strong = body.copy(fontWeight = FontWeight.SemiBold)
    val number = body.copy(fontFeatureSettings = "tnum")
    val small = TextStyle(fontSize = 13.sp, lineHeight = 18.sp)
}

@Composable
fun MacontrolTheme(isDark: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    val own = if (isDark) dark else light
    val scheme = (if (isDark) darkColorScheme() else lightColorScheme()).copy(
        primary = own.accent, onPrimary = Color.White, background = own.window, onBackground = own.text, surface = own.window, onSurface = own.text, onSurfaceVariant = own.quiet,
        surfaceContainer = own.bar, surfaceContainerLow = own.window, surfaceContainerHigh = own.card, surfaceContainerHighest = own.field, outline = own.quiet, outlineVariant = own.line,
        secondaryContainer = own.accent.copy(alpha = if (isDark) 0.32f else 0.14f), onSecondaryContainer = own.text, error = own.danger, onError = Color.White,
    )
    CompositionLocalProvider(LocalColors provides own) { MaterialTheme(scheme, typography = Typography(bodyLarge = Type.body, labelLarge = Type.strong), content = content) }
}

/** Line icons on a grid of 24, drawn for this app so that no icon library has to come along. */
object Icons {
    private fun icon(path: String, isFilled: Boolean = false): ImageVector = ImageVector.Builder(defaultWidth = 24.dp, defaultHeight = 24.dp, viewportWidth = 24f, viewportHeight = 24f).addPath(
        addPathNodes(path), fill = if (isFilled) SolidColor(Color.Black) else null, stroke = if (isFilled) null else SolidColor(Color.Black),
        strokeLineWidth = 1.8f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round,
    ).build()

    val storage = icon("M4 14 L6.3 6.6 Q6.8 5 8.4 5 H15.6 Q17.2 5 17.7 6.6 L20 14 M4 14 H20 V17 Q20 19 18 19 H6 Q4 19 4 17 Z M16.5 16.5 H16.51 M13.3 16.5 H13.31")
    val map = icon("M11 4 A8.2 8.2 0 1 0 20 13 H11 Z M14.5 3.5 A7.5 7.5 0 0 1 20.5 9.5 H14.5 Z")
    val clean = icon("M10 5.5 L11.7 10.3 L16.5 12 L11.7 13.7 L10 18.5 L8.3 13.7 L3.5 12 L8.3 10.3 Z M18.2 3.8 V7.8 M16.2 5.8 H20.2 M18.6 16.4 V19.6 M17 18 H20.2")
    val apps = icon("M5 4 H9 Q10 4 10 5 V9 Q10 10 9 10 H5 Q4 10 4 9 V5 Q4 4 5 4 Z M15 4 H19 Q20 4 20 5 V9 Q20 10 19 10 H15 Q14 10 14 9 V5 Q14 4 15 4 Z M5 14 H9 Q10 14 10 15 V19 Q10 20 9 20 H5 Q4 20 4 19 V15 Q4 14 5 14 Z M17 14 V20 M14 17 H20")
    val history = icon("M4 12 A8 8 0 1 0 6.4 6.3 M4 4.2 V7.8 H7.6 M12 8 V12.3 L14.8 14")
    val agent = icon("M9 4 H15 V7 H9 Z M9 5.5 H7.2 Q5.5 5.5 5.5 7.2 V18.8 Q5.5 20.5 7.2 20.5 H16.8 Q18.5 20.5 18.5 18.8 V7.2 Q18.5 5.5 16.8 5.5 H15 M9 11.5 H15 M9 15.5 H13")
    val flame = icon("M12.2 3 C12.6 6.6 17.6 8.6 17.6 14.4 A5.6 5.9 0 0 1 6.4 14.4 C6.4 11.8 7.9 10.4 8.7 8.6 C9.5 10 10.3 10.5 10.8 10.5 C11.4 8.2 10.9 5.4 12.2 3 Z")
    val flameOn = icon("M12.2 3 C12.6 6.6 17.6 8.6 17.6 14.4 A5.6 5.9 0 0 1 6.4 14.4 C6.4 11.8 7.9 10.4 8.7 8.6 C9.5 10 10.3 10.5 10.8 10.5 C11.4 8.2 10.9 5.4 12.2 3 Z", isFilled = true)
    val trash = icon("M4.5 6.5 H19.5 M9 6.5 V4.3 H15 V6.5 M6.3 6.5 L7.2 20 H16.8 L17.7 6.5 M10 10.2 V16.3 M14 10.2 V16.3")
    val folder = icon("M3 6.7 Q3 5 4.7 5 H9.3 L11.3 7 H19.3 Q21 7 21 8.7 V17.3 Q21 19 19.3 19 H4.7 Q3 19 3 17.3 Z", isFilled = true)
    val file = icon("M6.5 3.5 H13.5 L18 8 V20.5 H6.5 Z M13.5 3.5 V8 H18")
    val copies = icon("M8.5 8 H18.5 Q20 8 20 9.5 V18.5 Q20 20 18.5 20 H10 Q8.5 20 8.5 18.5 Z M15.5 5.5 Q15.5 4 14 4 H5.5 Q4 4 4 5.5 V14.5 Q4 16 5.5 16")
    val stack = icon("M12 4 L20 8.5 L12 13 L4 8.5 Z M4 13 L12 17.5 L20 13")
    val up = icon("M12 19 V5 M6 11 L12 5 L18 11")
    val back = icon("M19 12 H5 M11 6 L5 12 L11 18")
    val forward = icon("M9.5 6 L15.5 12 L9.5 18")
    val down = icon("M6 9.5 L12 15.5 L18 9.5")
    val again = icon("M20 12 A8 8 0 1 1 17.6 6.3 M20 4.2 V7.8 H16.4")
    val plus = icon("M12 5.5 V18.5 M5.5 12 H18.5")
    val check = icon("M5 12.8 L9.8 17.5 L19 7")
    val close = icon("M6.5 6.5 L17.5 17.5 M17.5 6.5 L6.5 17.5")
    val search = icon("M10.5 4 A6.5 6.5 0 1 0 10.5 17 A6.5 6.5 0 1 0 10.5 4 M15.4 15.4 L20 20")
    val info = icon("M12 3.7 A8.3 8.3 0 1 0 12 20.3 A8.3 8.3 0 1 0 12 3.7 M12 11.3 V16 M12 8 H12.01")
    val warning = icon("M12 4 L21 19.5 H3 Z M12 10 V14 M12 16.8 H12.01")
    val lock = icon("M6.2 11 H17.8 V20 H6.2 Z M8.5 11 V7.8 A3.5 3.5 0 0 1 15.5 7.8 V11")
    val chat = icon("M4 5 H20 V16 H11.5 L7.5 19.8 V16 H4 Z")
    val download = icon("M12 4 V15 M7 10.3 L12 15.3 L17 10.3 M5 20 H19")
    val computer = icon("M4 5 H20 V15.5 H4 Z M8.5 19.5 H15.5 M12 15.5 V19.5")
    val putBack = icon("M8.5 5 L4 9.5 L8.5 14 M4 9.5 H14.5 A5 5 0 0 1 14.5 19.5 H9")
}

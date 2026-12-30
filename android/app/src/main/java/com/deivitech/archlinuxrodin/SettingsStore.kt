package com.deivitech.archlinuxrodin

import android.content.Context
import android.graphics.Typeface
import android.net.Uri
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.termux.terminal.TerminalColorScheme
import com.termux.terminal.TerminalColors
import java.io.File
import java.util.Properties

data class RodinTheme(
    val id: String,
    val label: String,
    val background: Int,
    val foreground: Int,
    val cursor: Int,
    val palette: List<Int>
)

val RODIN_THEMES = listOf(
    RodinTheme(
        id = "arch",
        label = "Arch Dark",
        background = 0xFF0B0F14.toInt(),
        foreground = 0xFFE7EEF7.toInt(),
        cursor = 0xFF45C8FF.toInt(),
        palette = listOf(
            0xFF0F141B, 0xFFFF5F66, 0xFF7EE2A8, 0xFFF0B429,
            0xFF1793D1, 0xFFC58AF9, 0xFF45C8FF, 0xFFE7EEF7,
            0xFF5F7389, 0xFFFF8A8F, 0xFFA6F2C4, 0xFFFFD166,
            0xFF6EC7FF, 0xFFD9B3FF, 0xFF8FE6FF, 0xFFFFFFFF
        ).map { it.toInt() }
    ),
    RodinTheme(
        id = "amoled",
        label = "AMOLED",
        background = 0xFF000000.toInt(),
        foreground = 0xFFE6EDF3.toInt(),
        cursor = 0xFF00E5FF.toInt(),
        palette = listOf(
            0xFF111111, 0xFFFF5C5C, 0xFF7EE787, 0xFFE3B341,
            0xFF58A6FF, 0xFFBC8CFF, 0xFF56D4DD, 0xFFF0F6FC,
            0xFF6E7681, 0xFFFF7B72, 0xFFA5D6FF, 0xFFF2CC60,
            0xFF79C0FF, 0xFFD2A8FF, 0xFF76E3EA, 0xFFFFFFFF
        ).map { it.toInt() }
    ),
    RodinTheme(
        id = "dracula",
        label = "Dracula",
        background = 0xFF282A36.toInt(),
        foreground = 0xFFF8F8F2.toInt(),
        cursor = 0xFFFF79C6.toInt(),
        palette = listOf(
            0xFF21222C, 0xFFFF5555, 0xFF50FA7B, 0xFFF1FA8C,
            0xFFBD93F9, 0xFFFF79C6, 0xFF8BE9FD, 0xFFF8F8F2,
            0xFF6272A4, 0xFFFF6E6E, 0xFF69FF94, 0xFFFFFFA5,
            0xFFD6ACFF, 0xFFFF92D6, 0xFFA4FFFF, 0xFFFFFFFF
        ).map { it.toInt() }
    ),
    RodinTheme(
        id = "paper",
        label = "Paper",
        background = 0xFFF7F8FA.toInt(),
        foreground = 0xFF1F2937.toInt(),
        cursor = 0xFF1793D1.toInt(),
        palette = listOf(
            0xFF1F2937, 0xFFC62828, 0xFF2E7D32, 0xFF8D6E00,
            0xFF1565C0, 0xFF6A1B9A, 0xFF00695C, 0xFF6B7280,
            0xFF4B5563, 0xFFD32F2F, 0xFF388E3C, 0xFFAF8700,
            0xFF1976D2, 0xFF7B1FA2, 0xFF00796B, 0xFF111827
        ).map { it.toInt() }
    )
)

fun themeById(id: String): RodinTheme = RODIN_THEMES.firstOrNull { it.id == id } ?: RODIN_THEMES[0]

private fun hexColor(value: Int): String = String.format("#%06X", value and 0xFFFFFF)

fun RodinTheme.toProperties(): Properties = Properties().apply {
    setProperty("foreground", hexColor(foreground))
    setProperty("background", hexColor(background))
    setProperty("cursor", hexColor(cursor))
    palette.forEachIndexed { index, color -> setProperty("color$index", hexColor(color)) }
}

class SettingsStore(context: Context) {
    private val prefs = context.getSharedPreferences("archlinux_prefs", Context.MODE_PRIVATE)
    private val fontDir = File(context.filesDir, "fonts").apply { mkdirs() }
    private val customFontFile = File(fontDir, "terminal-font.ttf")

    var fontSize by mutableIntStateOf(prefs.getInt("font_size", 14))
    var themeId by mutableStateOf(prefs.getString("theme", "arch") ?: "arch")
    var fontMode by mutableStateOf(prefs.getString("font_mode", "mono") ?: "mono")
    var customFontName by mutableStateOf(prefs.getString("font_name", "") ?: "")
    var showExtraKeys by mutableStateOf(prefs.getBoolean("extra_keys", true))

    val theme: RodinTheme get() = themeById(themeId)

    fun updateFontSize(value: Int) {
        fontSize = value.coerceIn(8, 32)
        prefs.edit().putInt("font_size", fontSize).apply()
    }

    fun updateTheme(id: String) {
        themeId = id
        prefs.edit().putString("theme", id).apply()
    }

    fun updateFontMode(mode: String) {
        fontMode = mode
        prefs.edit().putString("font_mode", mode).apply()
    }

    fun updateShowExtraKeys(value: Boolean) {
        showExtraKeys = value
        prefs.edit().putBoolean("extra_keys", value).apply()
    }

    fun importFont(context: Context, uri: Uri): Boolean {
        return try {
            val input = context.contentResolver.openInputStream(uri) ?: return false
            input.use { source ->
                customFontFile.outputStream().use { target -> source.copyTo(target) }
            }
            val typeface = Typeface.createFromFile(customFontFile)
            fontMode = "custom"
            customFontName = uri.lastPathSegment?.substringAfterLast('/') ?: "fonte personalizada"
            prefs.edit().putString("font_mode", "custom").putString("font_name", customFontName).apply()
            typeface != null
        } catch (_: Throwable) {
            false
        }
    }

    fun typeface(): Typeface {
        if (fontMode == "custom" && customFontFile.isFile) {
            return try { Typeface.createFromFile(customFontFile) } catch (_: Throwable) { Typeface.MONOSPACE }
        }
        return when (fontMode) {
            "sans" -> Typeface.SANS_SERIF
            "serif" -> Typeface.SERIF
            else -> Typeface.MONOSPACE
        }
    }

    fun applyScheme() {
        val props = theme.toProperties()
        TerminalColors.COLOR_SCHEME.updateWith(props)
    }
}

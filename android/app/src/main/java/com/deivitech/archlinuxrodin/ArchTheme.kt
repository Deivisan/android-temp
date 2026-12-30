package com.deivitech.archlinuxrodin

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val ArchColors = darkColorScheme(
    primary = Color(0xFF1793D1),
    onPrimary = Color.White,
    secondary = Color(0xFF45C8FF),
    background = Color(0xFF0B0F14),
    onBackground = Color(0xFFE7EEF7),
    surface = Color(0xFF111A25),
    onSurface = Color(0xFFE7EEF7),
    surfaceVariant = Color(0xFF162331),
    onSurfaceVariant = Color(0xFFB7C8DC),
    outline = Color(0xFF2A4055),
    error = Color(0xFFFF6B6B),
    onError = Color(0xFF1B0707)
)

@Composable
fun ArchTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = ArchColors, content = content)
}

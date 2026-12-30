package com.deivitech.archlinuxrodin

import android.content.Context
import android.content.Intent
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.isImeVisible
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import com.termux.terminal.TerminalSession
import com.termux.view.TerminalView
import kotlin.math.roundToInt

private val PanelColor = Color(0xFF0B1219)
private val StripColor = Color(0xFF090E14)
private val TextColor = Color(0xFFE7EEF7)
private val DimColor = Color(0xFF7F93A8)
private val AccentColor = Color(0xFF1793D1)
private val BrightAccent = Color(0xFF45C8FF)

@Composable
fun ArchTerminalScreen(app: ArchApp) {
    val settings = app.settings
    val manager = app.sessions
    val modifierKeys = remember { TerminalModifiers() }
    var showSettings by remember { mutableStateOf(false) }
    val imeVisible = WindowInsets.isImeVisible
    val theme = settings.theme
    val background = Color(theme.background)

    LaunchedEffect(settings.themeId) { manager.applyTheme() }
    BackHandler(enabled = showSettings) { showSettings = false }

    Box(Modifier.fillMaxSize().background(background)) {
        Column(
            Modifier.fillMaxSize()
                .imePadding()
                .statusBarsPadding()
                .navigationBarsPadding()
        ) {
            TopBar(
                onNewTab = { manager.newTab() },
                onSplit = { orientation -> manager.splitActive(orientation) },
                onClosePane = { manager.focusedSessionId?.let { manager.closeSession(it) } },
                keyboardVisible = imeVisible,
                onKeyboard = { if (imeVisible) TerminalBridge.hideKeyboard() else TerminalBridge.showKeyboard() },
                onSettings = { showSettings = true }
            )
            TabStrip(manager)
            Box(Modifier.weight(1f).fillMaxWidth()) {
                val tab = manager.activeTab
                if (tab == null) {
                    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        Text("Nenhuma sessão", color = DimColor)
                    }
                } else {
                    PaneTree(tab.root, manager, settings, modifierKeys, Modifier.fillMaxSize(), tab.root is SplitPane)
                }
            }
            if (settings.showExtraKeys) ExtraKeys(manager, modifierKeys)
        }
        if (showSettings) {
            SettingsSheet(settings = settings, onDismiss = { showSettings = false })
        }
    }
}

@Composable
private fun TopBar(
    onNewTab: () -> Unit,
    onSplit: (SplitOrientation) -> Unit,
    onClosePane: () -> Unit,
    keyboardVisible: Boolean,
    onKeyboard: () -> Unit,
    onSettings: () -> Unit
) {
    var splitMenu by remember { mutableStateOf(false) }
    Row(
        Modifier.fillMaxWidth().height(46.dp).background(PanelColor).padding(horizontal = 9.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        androidx.compose.foundation.Image(
            painter = painterResource(R.drawable.ic_arch_logo),
            contentDescription = "Arch Linux",
            colorFilter = ColorFilter.tint(BrightAccent),
            modifier = Modifier.size(25.dp)
        )
        Spacer(Modifier.width(8.dp))
        Text("ArchLinux", color = TextColor, fontWeight = FontWeight.Bold, fontSize = 16.sp)
        Spacer(Modifier.width(6.dp))
        Text("Rodin", color = DimColor, fontSize = 10.5.sp, modifier = Modifier.padding(top = 3.dp))
        Spacer(Modifier.weight(1f))
        GlyphButton("+", onClick = onNewTab)
        Box {
            GlyphButton("◫", onClick = { splitMenu = true })
            DropdownMenu(expanded = splitMenu, onDismissRequest = { splitMenu = false }) {
                DropdownMenuItem(text = { Text("Dividir na vertical") }, onClick = { onSplit(SplitOrientation.VERTICAL); splitMenu = false })
                DropdownMenuItem(text = { Text("Dividir na horizontal") }, onClick = { onSplit(SplitOrientation.HORIZONTAL); splitMenu = false })
                DropdownMenuItem(text = { Text("Fechar painel") }, onClick = { onClosePane(); splitMenu = false })
            }
        }
        GlyphButton("⌨", active = keyboardVisible, onClick = onKeyboard)
        GlyphButton("⚙", onClick = onSettings)
    }
}

@Composable
private fun TabStrip(manager: SessionManager) {
    Row(
        Modifier.fillMaxWidth().height(36.dp).background(StripColor)
            .horizontalScroll(rememberScrollState()).padding(horizontal = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        manager.tabs.forEach { tab ->
            val active = tab.id == manager.activeTabId
            Row(
                Modifier.padding(end = 3.dp)
                    .clip(RoundedCornerShape(topStart = 8.dp, topEnd = 8.dp))
                    .background(if (active) Color(0xFF162331) else Color.Transparent)
                    .clickable { manager.selectTab(tab.id) }
                    .padding(horizontal = 10.dp, vertical = 6.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    tab.title,
                    color = if (active) TextColor else DimColor,
                    fontSize = 11.5.sp,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                if (manager.tabs.size > 1) {
                    Spacer(Modifier.width(6.dp))
                    Text(
                        "×",
                        color = if (active) BrightAccent else DimColor,
                        fontWeight = FontWeight.Bold,
                        fontSize = 13.sp,
                        modifier = Modifier.clickable { manager.closeTab(tab.id) }.padding(horizontal = 2.dp)
                    )
                }
            }
        }
        GlyphButton("+", onClick = { manager.newTab() }, modifier = Modifier.size(30.dp), fontSize = 16.sp)
    }
}

@Composable
private fun GlyphButton(
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    active: Boolean = false,
    fontSize: TextUnit = 18.sp
) {
    Box(
        modifier = modifier.size(37.dp).clip(RoundedCornerShape(9.dp))
            .background(if (active) Color(0x331793D1) else Color.Transparent)
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        Text(label, color = if (active) BrightAccent else Color(0xFF9BB0C7), fontSize = fontSize, fontWeight = FontWeight.SemiBold)
    }
}

@Composable
private fun PaneTree(node: PaneNode, manager: SessionManager, settings: SettingsStore, modifiers: TerminalModifiers, modifier: Modifier, showClose: Boolean = false) {
    when (node) {
        is SessionPane -> TerminalPane(node.id, manager, settings, modifiers, modifier, showClose)
        is SplitPane -> {
            val ratio = node.ratio.coerceIn(0.15f, 0.85f)
            if (node.orientation == SplitOrientation.HORIZONTAL) {
                Row(modifier.fillMaxSize()) {
                    Box(Modifier.weight(ratio).fillMaxHeight()) {
                        PaneTree(node.first, manager, settings, modifiers, Modifier.fillMaxSize(), true)
                    }
                    Box(Modifier.width(2.dp).fillMaxHeight().background(Color(0xFF1E3448)))
                    Box(Modifier.weight(1f - ratio).fillMaxHeight()) {
                        PaneTree(node.second, manager, settings, modifiers, Modifier.fillMaxSize(), true)
                    }
                }
            } else {
                Column(modifier.fillMaxSize()) {
                    Box(Modifier.weight(ratio).fillMaxWidth()) {
                        PaneTree(node.first, manager, settings, modifiers, Modifier.fillMaxSize(), true)
                    }
                    Box(Modifier.height(2.dp).fillMaxWidth().background(Color(0xFF1E3448)))
                    Box(Modifier.weight(1f - ratio).fillMaxWidth()) {
                        PaneTree(node.second, manager, settings, modifiers, Modifier.fillMaxSize(), true)
                    }
                }
            }
        }
    }
}

@Composable
private fun TerminalPane(sessionId: String, manager: SessionManager, settings: SettingsStore, modifiers: TerminalModifiers, modifier: Modifier, showClose: Boolean = false) {
    val theme = settings.theme
    val focused = manager.focusedSessionId == sessionId
    val status = manager.statuses[sessionId]
    val session = manager.sessionMap[sessionId]
    Box(
        modifier.fillMaxSize().background(Color(theme.background))
            .border(if (focused) 1.dp else 0.dp, Color(0x6632C5FF))
    ) {
        if (session != null) {
            key(sessionId) {
                TerminalSurface(session, sessionId, manager, settings, modifiers)
            }
        } else {
            Text("Sessão indisponível", color = DimColor, modifier = Modifier.align(Alignment.Center))
        }
        if (status?.running == false) {
            FinishedOverlay(sessionId, status.exitCode, manager)
        }
        if (showClose) {
            Box(
                Modifier.align(Alignment.TopEnd).padding(6.dp).size(30.dp)
                    .clip(RoundedCornerShape(8.dp)).background(Color(0xDD0B1219))
                    .border(1.dp, Color(0xFF2A4055), RoundedCornerShape(8.dp))
                    .clickable { manager.closeSession(sessionId) },
                contentAlignment = Alignment.Center
            ) {
                Text("×", color = BrightAccent, fontWeight = FontWeight.Bold, fontSize = 17.sp)
            }
        }
    }
}

@Composable
private fun TerminalSurface(session: TerminalSession, sessionId: String, manager: SessionManager, settings: SettingsStore, modifiers: TerminalModifiers) {
    val context = LocalContext.current
    val applied = remember { arrayOf("") }
    fun applyKey(): String = "${settings.fontSize}|${settings.fontMode}|${settings.customFontName}|${settings.themeId}"
    AndroidView(
        modifier = Modifier.fillMaxSize(),
        factory = { ctx ->
            TerminalView(ctx, null).apply {
                setBackgroundColor(settings.theme.background)
                setTerminalViewClient(
                    AppTerminalViewClient(
                        modifierKeys = modifiers,
                        onTap = {
                            manager.focusedSessionId = sessionId
                            TerminalBridge.setView(this)
                            TerminalBridge.showKeyboard()
                        },
                        onZoom = { increase -> settings.updateFontSize(settings.fontSize + if (increase) 1 else -1) }
                    )
                )
                setTextSize((settings.fontSize * resources.displayMetrics.density).roundToInt().coerceAtLeast(8))
                setTypeface(settings.typeface())
                attachSession(session)
                TerminalBridge.register(sessionId, this)
                isFocusable = true
                isFocusableInTouchMode = true
                setOnFocusChangeListener { view, hasFocus ->
                    if (hasFocus && view is TerminalView) {
                        manager.focusedSessionId = sessionId
                        TerminalBridge.setView(view)
                    }
                }
                postDelayed({
                    requestFocus()
                    TerminalBridge.setView(this)
                }, 180)
                applied[0] = applyKey()
            }
        },
        update = { view ->
            val key = applyKey()
            if (applied[0] != key) {
                view.setBackgroundColor(settings.theme.background)
                view.setTextSize((settings.fontSize * view.resources.displayMetrics.density).roundToInt().coerceAtLeast(8))
                view.setTypeface(settings.typeface())
                applied[0] = key
            }
            val current = manager.sessionMap[sessionId]
            if (current != null) view.attachSession(current)
            view.invalidate()
        }
    )
}

@Composable
private fun FinishedOverlay(sessionId: String, exitCode: Int?, manager: SessionManager) {
    val context = LocalContext.current
    val rootProblem = exitCode == 1 || exitCode == 127 || exitCode == null
    Box(Modifier.fillMaxSize().background(Color(0xCC0B0F14)), contentAlignment = Alignment.Center) {
        Column(
            Modifier.padding(22.dp).clip(RoundedCornerShape(16.dp)).background(Color(0xFF111A25))
                .border(1.dp, Color(0xFF2A4055), RoundedCornerShape(16.dp)).padding(20.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text("Sessão encerrada", color = TextColor, fontWeight = FontWeight.Bold, fontSize = 17.sp)
            Spacer(Modifier.height(8.dp))
            Text(
                if (rootProblem) {
                    "Falta liberar o root para o ArchLinux. Abra o KernelSU → Superusuário → ative ArchLinux e toque em Reconectar. Se o ArchLinux ainda não foi instalado, instale o módulo primeiro." +
                        (exitCode?.let { " (código $it)" } ?: "")
                } else {
                    "Esta sessão terminou (código $exitCode). Toque em Nova sessão para abrir outro shell."
                },
                color = Color(0xFFB7C8DC), fontSize = 12.5.sp, lineHeight = 18.sp
            )
            Spacer(Modifier.height(14.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                if (rootProblem) {
                    Button(onClick = { openKernelSU(context) }) {
                        Text("Abrir KernelSU")
                    }
                }
                Button(onClick = { manager.restartSession(sessionId) }) {
                    Text(if (rootProblem) "Reconectar" else "Nova sessão")
                }
            }
        }
    }
}

private fun openKernelSU(context: Context) {
    for (pkg in listOf("com.rifsxd.ksunext", "me.weishu.kernelsu", "com.rifsxd.ksu")) {
        val intent = context.packageManager.getLaunchIntentForPackage(pkg) ?: continue
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
        return
    }
}

@Composable
private fun ExtraKeys(manager: SessionManager, modifiers: TerminalModifiers) {
    Row(
        Modifier.fillMaxWidth().height(42.dp).background(PanelColor)
            .horizontalScroll(rememberScrollState()).padding(horizontal = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(2.dp)
    ) {
        ExtraKey("ESC") { manager.writeToFocused("") }
        ExtraKey("TAB") { manager.writeToFocused("	") }
        ExtraKey("CTRL", active = modifiers.ctrl) { modifiers.ctrl = !modifiers.ctrl }
        ExtraKey("ALT", active = modifiers.alt) { modifiers.alt = !modifiers.alt }
        ExtraKey("SHIFT", active = modifiers.shift) { modifiers.shift = !modifiers.shift }
        ExtraKey("←") { manager.writeToFocused("[D") }
        ExtraKey("↑") { manager.writeToFocused("[A") }
        ExtraKey("↓") { manager.writeToFocused("[B") }
        ExtraKey("→") { manager.writeToFocused("[C") }
        ExtraKey("HOME") { manager.writeToFocused("[H") }
        ExtraKey("END") { manager.writeToFocused("[F") }
        ExtraKey("PGUP") { manager.writeToFocused("[5~") }
        ExtraKey("PGDN") { manager.writeToFocused("[6~") }
        ExtraKey("^C") { manager.writeToFocused("") }
        ExtraKey("^D") { manager.writeToFocused("") }
        ExtraKey("^Z") { manager.writeToFocused("") }
        ExtraKey("|") { manager.writeToFocused("|") }
        ExtraKey("~") { manager.writeToFocused("~") }
        ExtraKey("/") { manager.writeToFocused("/") }
        ExtraKey("-") { manager.writeToFocused("-") }
    }
}

@Composable
private fun ExtraKey(label: String, active: Boolean = false, onClick: () -> Unit) {
    Box(
        Modifier.height(32.dp).clip(RoundedCornerShape(7.dp))
            .background(if (active) Color(0x441793D1) else Color(0xFF111A25))
            .border(1.dp, if (active) BrightAccent else Color(0xFF1E3448), RoundedCornerShape(7.dp))
            .clickable(onClick = onClick).padding(horizontal = 10.dp),
        contentAlignment = Alignment.Center
    ) {
        Text(label, color = if (active) BrightAccent else Color(0xFF9BB0C7), fontSize = 10.5.sp, fontWeight = FontWeight.SemiBold)
    }
}

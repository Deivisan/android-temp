package com.deivitech.archlinuxrodin

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.termux.terminal.TerminalSession
import java.util.UUID

enum class SplitOrientation { HORIZONTAL, VERTICAL }

data class SessionStatus(val running: Boolean, val exitCode: Int? = null)

sealed interface PaneNode {
    val id: String
}

data class SessionPane(override val id: String) : PaneNode

data class SplitPane(
    override val id: String,
    val orientation: SplitOrientation,
    val ratio: Float,
    val first: PaneNode,
    val second: PaneNode
) : PaneNode

data class TabState(val id: String, val title: String, val root: PaneNode)

class SessionManager(context: Context, private val settings: SettingsStore) {
    private val appContext = context.applicationContext
    val tabs = mutableStateListOf<TabState>()
    var activeTabId by mutableStateOf<String?>(null)
    var focusedSessionId by mutableStateOf<String?>(null)
    val sessionMap = mutableStateMapOf<String, TerminalSession>()
    val statuses = mutableStateMapOf<String, SessionStatus>()
    private val sessionNames = mutableMapOf<String, String>()
    private var sessionSeq = 0

    init {
        settings.applyScheme()
        newTab()
    }

    val activeTab: TabState?
        get() = tabs.firstOrNull { it.id == activeTabId } ?: tabs.firstOrNull()

    private fun terminalEnv(): Array<String> = arrayOf(
        "HOME=/root",
        "TERM=xterm-256color",
        "COLORTERM=truecolor",
        "LANG=C.UTF-8",
        "LC_ALL=C.UTF-8",
        "PATH=/system/bin:/system/xbin:/product/bin:/apex/com.android.runtime/bin:/apex/com.android.art/bin:/usr/bin:/bin",
        "ANDROID_ROOT=/system",
        "ANDROID_DATA=/data"
    )

    // Portal: cada aba/painel anexa a uma sessao tmux persistente do chroot
    // (rodin, rodin-2, ...). O processo vive no tmux (root/boot), nao no app:
    // Force Stop ou fechar o app so desconecta o cliente; reabrir reanexa.
    private fun buildSession(id: String, name: String): TerminalSession {
        val session = TerminalSession(
            "/system/bin/su",
            "/",
            arrayOf("/system/bin/su", "-c", "exec /data/adb/arch-enter -s $name"),
            terminalEnv(),
            2400,
            AppTerminalSessionClient(appContext, this, id)
        )
        session.mSessionName = "Rodin"
        return session
    }

    private fun newSessionId(): String {
        val id = UUID.randomUUID().toString()
        sessionSeq += 1
        val name = if (sessionSeq == 1) "rodin" else "rodin-$sessionSeq"
        sessionNames[id] = name
        sessionMap[id] = buildSession(id, name)
        statuses[id] = SessionStatus(true)
        return id
    }

    fun newTab() {
        val id = newSessionId()
        val tabId = UUID.randomUUID().toString()
        tabs.add(TabState(tabId, if (tabs.isEmpty()) "Rodin" else "Rodin ${tabs.size + 1}", SessionPane(id)))
        activeTabId = tabId
        focusedSessionId = id
    }

    fun closeTab(tabId: String) {
        val index = tabs.indexOfFirst { it.id == tabId }
        if (index < 0) return
        val tab = tabs[index]
        sessionIds(tab.root).forEach { closeSession(it, removeTab = false) }
        tabs.removeAt(index)
        if (tabs.isEmpty()) {
            newTab()
        } else {
            if (activeTabId == tabId) activeTabId = tabs[(index - 1).coerceAtLeast(0)].id
            focusedSessionId = firstLeaf(activeTab?.root)
        }
    }

    fun selectTab(tabId: String) {
        if (tabs.none { it.id == tabId }) return
        activeTabId = tabId
        focusedSessionId = firstLeaf(tabs.first { it.id == tabId }.root)
    }

    fun splitActive(orientation: SplitOrientation) {
        val target = focusedSessionId ?: firstLeaf(activeTab?.root) ?: return
        splitSession(target, orientation)
    }

    fun splitSession(sessionId: String, orientation: SplitOrientation) {
        val index = tabs.indexOfFirst { containsSession(it.root, sessionId) }
        if (index < 0) return
        val tab = tabs[index]
        if (countLeaves(tab.root) >= 4) return
        val newId = newSessionId()
        val newRoot = replaceLeaf(tab.root, sessionId) { leaf ->
            SplitPane(
                id = UUID.randomUUID().toString(),
                orientation = orientation,
                ratio = 0.5f,
                first = leaf,
                second = SessionPane(newId)
            )
        }
        tabs[index] = tab.copy(root = newRoot)
        activeTabId = tab.id
        focusedSessionId = newId
    }

    fun closeSession(sessionId: String, removeTab: Boolean = true) {
        sessionMap[sessionId]?.finishIfRunning()
        sessionMap.remove(sessionId)
        statuses.remove(sessionId)
        sessionNames.remove(sessionId)
        if (focusedSessionId == sessionId) focusedSessionId = null
        if (!removeTab) return
        val index = tabs.indexOfFirst { containsSession(it.root, sessionId) }
        if (index < 0) return
        val tab = tabs[index]
        if (tab.root is SessionPane) {
            closeTab(tab.id)
            return
        }
        val newRoot = removeLeaf(tab.root, sessionId)
        if (newRoot == null) {
            closeTab(tab.id)
            return
        }
        tabs[index] = tab.copy(root = newRoot)
        if (focusedSessionId == null) focusedSessionId = firstLeaf(newRoot)
    }

    fun restartSession(sessionId: String) {
        val old = sessionMap[sessionId]
        if (old != null && old.isRunning) old.finishIfRunning()
        try {
            val name = sessionNames[sessionId] ?: "rodin"
            sessionMap[sessionId] = buildSession(sessionId, name)
            statuses[sessionId] = SessionStatus(true)
            focusedSessionId = sessionId
        } catch (t: Throwable) {
            statuses[sessionId] = SessionStatus(false, 1)
        }
    }

    fun focusedSession(): TerminalSession? = focusedSessionId?.let { sessionMap[it] }

    fun writeToFocused(data: String) {
        focusedSession()?.write(data)
    }

    fun onSessionFinished(session: TerminalSession, exitCode: Int) {
        val id = sessionMap.entries.firstOrNull { it.value === session }?.key ?: return
        statuses[id] = SessionStatus(false, exitCode)
        // Saida normal de uma aba/painel: fecha so aquele painel se existem outros.
        if (exitCode == 0) {
            val total = tabs.sumOf { countLeaves(it.root) }
            if (total > 1) closeSession(id)
        }
    }

    fun applyTheme() {
        settings.applyScheme()
        sessionMap.values.forEach { session ->
            session.getEmulator()?.let { emulator ->
                emulator.mColors.reset()
            }
        }
    }

    private fun sessionIds(node: PaneNode): List<String> = when (node) {
        is SessionPane -> listOf(node.id)
        is SplitPane -> sessionIds(node.first) + sessionIds(node.second)
    }

    private fun countLeaves(node: PaneNode): Int = when (node) {
        is SessionPane -> 1
        is SplitPane -> countLeaves(node.first) + countLeaves(node.second)
    }

    private fun containsSession(node: PaneNode, sessionId: String): Boolean = when (node) {
        is SessionPane -> node.id == sessionId
        is SplitPane -> containsSession(node.first, sessionId) || containsSession(node.second, sessionId)
    }

    private fun firstLeaf(node: PaneNode?): String? = when (node) {
        null -> null
        is SessionPane -> node.id
        is SplitPane -> firstLeaf(node.first)
    }

    private fun replaceLeaf(node: PaneNode, sessionId: String, transform: (PaneNode) -> PaneNode): PaneNode = when (node) {
        is SessionPane -> if (node.id == sessionId) transform(node) else node
        is SplitPane -> node.copy(
            first = replaceLeaf(node.first, sessionId, transform),
            second = replaceLeaf(node.second, sessionId, transform)
        )
    }

    private fun removeLeaf(node: PaneNode, sessionId: String): PaneNode? = when (node) {
        is SessionPane -> if (node.id == sessionId) null else node
        is SplitPane -> {
            val first = removeLeaf(node.first, sessionId)
            val second = removeLeaf(node.second, sessionId)
            when {
                first == null -> second
                second == null -> first
                else -> node.copy(first = first, second = second)
            }
        }
    }
}

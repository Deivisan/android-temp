package com.deivitech.archlinuxrodin

import android.content.Context
import android.view.inputmethod.InputMethodManager
import com.termux.view.TerminalView
import java.lang.ref.WeakReference

object TerminalBridge {
    private var focusedView: WeakReference<TerminalView>? = null
    private val views = HashMap<String, WeakReference<TerminalView>>()

    fun setView(view: TerminalView) {
        focusedView = WeakReference(view)
    }

    fun register(sessionId: String, view: TerminalView) {
        views[sessionId] = WeakReference(view)
        focusedView = WeakReference(view)
    }

    fun onScreenUpdated(sessionId: String) {
        views[sessionId]?.get()?.onScreenUpdated()
    }

    fun onColorsChanged(sessionId: String) {
        views[sessionId]?.get()?.invalidate()
    }

    fun showKeyboard() {
        val view = focusedView?.get() ?: return
        view.requestFocus()
        val imm = view.context.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        imm.showSoftInput(view, InputMethodManager.SHOW_IMPLICIT)
    }

    fun hideKeyboard() {
        val view = focusedView?.get() ?: return
        val imm = view.context.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        imm.hideSoftInputFromWindow(view.windowToken, 0)
    }
}

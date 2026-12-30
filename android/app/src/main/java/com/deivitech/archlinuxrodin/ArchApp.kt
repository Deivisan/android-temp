package com.deivitech.archlinuxrodin

import android.app.Application

class ArchApp : Application() {
    lateinit var settings: SettingsStore
        private set
    lateinit var sessions: SessionManager
        private set

    override fun onCreate() {
        super.onCreate()
        settings = SettingsStore(this)
        sessions = SessionManager(this, settings)
    }
}

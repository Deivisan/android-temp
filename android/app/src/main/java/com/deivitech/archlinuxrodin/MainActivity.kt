package com.deivitech.archlinuxrodin

import android.os.Bundle
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.core.view.WindowCompat

const val REOPEN_NOTIF_ID = 1001

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.isAppearanceLightStatusBars = false
        controller.isAppearanceLightNavigationBars = false
        try {
            (getSystemService(NOTIFICATION_SERVICE) as android.app.NotificationManager).cancel(REOPEN_NOTIF_ID)
        } catch (_: Throwable) {}
        val app = application as ArchApp
        setContent {
            ArchTheme {
                ArchTerminalScreen(app)
            }
        }
    }
}

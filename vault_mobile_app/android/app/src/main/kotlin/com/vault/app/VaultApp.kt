package com.vault.app

import android.content.Intent
import android.os.Build
import io.flutter.app.FlutterApplication

class VaultApp : FlutterApplication() {

    override fun onCreate() {
        super.onCreate()
        val intent = Intent(this, VaultBackendService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }
}

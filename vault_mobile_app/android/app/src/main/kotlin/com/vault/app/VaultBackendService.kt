package com.vault.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import com.chaquo.python.Python
import com.chaquo.python.android.AndroidPlatform
import java.io.File
import java.io.FileWriter
import java.io.PrintWriter

class VaultBackendService : Service() {

    private var serverThread: Thread? = null
    private val logFile: File get() = File(filesDir, "backend.log")

    private fun log(msg: String) {
        try {
            FileWriter(logFile, true).use { w ->
                w.write("${System.currentTimeMillis()} $msg\n")
            }
        } catch (_: Exception) {
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startInForeground()
        if (serverThread?.isAlive != true) {
            log("service: starting python backend")
            serverThread = Thread {
                try {
                    if (!Python.isStarted()) {
                        log("service: Python.start()")
                        Python.start(AndroidPlatform(applicationContext))
                        log("service: Python.start() done")
                    }
                    log("service: loading server module")
                    Python.getInstance()
                        .getModule("server")
                        .callAttr("start", filesDir.absolutePath)
                    log("service: server.start() returned (uvicorn stopped)")
                } catch (t: Throwable) {
                    log("service: python backend FAILED")
                    try {
                        PrintWriter(FileWriter(logFile, true), true).use { w ->
                            t.printStackTrace(w)
                        }
                    } catch (_: Exception) {
                    }
                }
            }.apply {
                name = "vault-python-backend"
            }.also {
                it.start()
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        try {
            if (Python.isStarted()) {
                Python.getInstance().getModule("server").callAttr("stop")
            }
        } catch (t: Throwable) {
            t.printStackTrace()
        }
        serverThread?.interrupt()
        super.onDestroy()
    }

    private fun startInForeground() {
        val channelId = "vault_backend"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            val channel = NotificationChannel(
                channelId,
                "VAULT Backend",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Runs the embedded VAULT API on this device"
            }
            manager.createNotificationChannel(channel)
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_vault)
            .setContentTitle("VAULT")
            .setContentText("Local backend is running")
            .setOngoing(true)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(1, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(1, notification)
        }
    }
}

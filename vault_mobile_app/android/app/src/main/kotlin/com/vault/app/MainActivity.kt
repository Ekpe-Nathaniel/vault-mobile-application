package com.vault.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vault/backend")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getBackendLog" -> {
                        val logFile = File(filesDir, "backend.log")
                        val content = if (logFile.exists()) logFile.readText() else ""
                        result.success(content)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

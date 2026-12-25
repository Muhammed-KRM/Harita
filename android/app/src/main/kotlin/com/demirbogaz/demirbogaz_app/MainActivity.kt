package com.demirbogaz.demirbogaz_app

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.demirbogaz.map/fg_service"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val title = call.argument<String>("title")
                        val body = call.argument<String>("body")
                        val intent = Intent(this, SyncForegroundService::class.java).apply {
                            action = SyncForegroundService.ACTION_START
                            putExtra(SyncForegroundService.EXTRA_TITLE, title)
                            putExtra(SyncForegroundService.EXTRA_BODY, body)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    }
                    "update" -> {
                        val title = call.argument<String>("title")
                        val body = call.argument<String>("body")
                        val intent = Intent(this, SyncForegroundService::class.java).apply {
                            action = SyncForegroundService.ACTION_UPDATE
                            putExtra(SyncForegroundService.EXTRA_TITLE, title)
                            putExtra(SyncForegroundService.EXTRA_BODY, body)
                        }
                        startService(intent)
                        result.success(true)
                    }
                    "stop" -> {
                        val intent = Intent(this, SyncForegroundService::class.java).apply {
                            action = SyncForegroundService.ACTION_STOP
                        }
                        startService(intent)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

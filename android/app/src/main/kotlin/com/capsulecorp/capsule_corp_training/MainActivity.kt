package com.capsulecorp.capsule_corp_training

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // El otro lado está en lib/core/services/rest_alarm_stub.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "capsule/rest")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "keepAwake" ->
                        if (call.arguments == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                    "askPermission" -> RestAlarm.askPermission(this)
                    "schedule" -> RestAlarm.schedule(this, (call.arguments as Number).toLong())
                    "cancel" -> RestAlarm.cancel(this)
                    "beep" -> if (RestAlarm.appVisible) RestAlarm.beep(this)
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                result.success(null)
            }
    }

    override fun onStart() {
        super.onStart()
        RestAlarm.appVisible = true
        RestAlarm.dismiss(this)
    }

    override fun onStop() {
        RestAlarm.appVisible = false
        super.onStop()
    }
}

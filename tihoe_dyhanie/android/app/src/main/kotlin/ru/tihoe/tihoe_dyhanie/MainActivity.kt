package ru.tihoe.tihoe_dyhanie

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Небольшой канал для двух системных возможностей:
 *  - удержание экрана включённым (флаг окна FLAG_KEEP_SCREEN_ON, разрешений не требует);
 *  - короткая вибрация (обычное разрешение VIBRATE, выдаётся при установке без запроса).
 */
class MainActivity : FlutterActivity() {
    private val channelName = "tihoe/device"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "capabilities" -> {
                        val vibrator = vibrator()
                        result.success(
                            mapOf(
                                "hasVibrator" to (vibrator?.hasVibrator() == true),
                                "hasAmplitudeControl" to (vibrator?.hasAmplitudeControl() == true),
                            )
                        )
                    }
                    "keepScreenOn" -> {
                        val on = call.argument<Boolean>("on") == true
                        runOnUiThread {
                            if (on) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                        }
                        result.success(null)
                    }
                    "vibrate" -> {
                        val ms = (call.argument<Int>("ms") ?: 50).coerceIn(10, 300).toLong()
                        val vibrator = vibrator()
                        if (vibrator != null && vibrator.hasVibrator()) {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                // Мягкая амплитуда, если устройство умеет ею управлять.
                                val amplitude =
                                    if (vibrator.hasAmplitudeControl()) 90 else VibrationEffect.DEFAULT_AMPLITUDE
                                vibrator.vibrate(VibrationEffect.createOneShot(ms, amplitude))
                            } else {
                                @Suppress("DEPRECATION")
                                vibrator.vibrate(ms)
                            }
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun vibrator(): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
}

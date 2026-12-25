package app.mr1.taaa

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // True edge-to-edge across status bar, camera cutout, and 3-button / gesture nav bar
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isStatusBarContrastEnforced = false
            window.isNavigationBarContrastEnforced = false
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Home screen prayer widget updater
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.mr1.taaa/widget")
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val city = call.argument<String>("city") ?: "القاهرة"
                    val nextName = call.argument<String>("nextName") ?: "الصلاة القادمة"
                    val nextTime = call.argument<String>("nextTime") ?: "--:--"
                    val hijri = call.argument<String>("hijri") ?: ""
                    TaaaPrayerWidgetProvider.saveAndRefresh(
                        applicationContext,
                        city,
                        nextName,
                        nextTime,
                        hijri
                    )
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }

        // Optional "Display over other apps" permission for full-screen Azan alert
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.mr1.taaa/overlay")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canDrawOverlays" -> {
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(applicationContext)
                        } else {
                            true
                        }
                        result.success(granted)
                    }
                    "requestOverlayPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                            !Settings.canDrawOverlays(applicationContext)
                        ) {
                            try {
                                val intent = Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName")
                                ).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(true)
                        }
                    }
                    "scheduleOverlayAlarms" -> {
                        @Suppress("UNCHECKED_CAST")
                        val items = (call.argument<List<Map<String, Any>>>("items")) ?: emptyList()
                        AdhanOverlayReceiver.scheduleAlarms(applicationContext, items)
                        result.success(true)
                    }
                    "cancelOverlayAlarms" -> {
                        AdhanOverlayReceiver.cancelAll(applicationContext)
                        result.success(true)
                    }
                    "testOverlayNow" -> {
                        val prayerName = call.argument<String>("prayerName") ?: "العصر"
                        val prayerIndex = call.argument<Int>("prayerIndex") ?: -1
                        val playSound = call.argument<Boolean>("playSound") ?: true
                        val playDuaa = call.argument<Boolean>("playDuaa") ?: true
                        val voiceName = call.argument<String>("voiceName") ?: ""
                        val voicePath = call.argument<String>("voicePath") ?: ""
                        val svc = Intent(applicationContext, AdhanOverlayService::class.java).apply {
                            action = AdhanOverlayService.ACTION_SHOW
                            putExtra(AdhanOverlayService.EXTRA_PRAYER_NAME, prayerName)
                            putExtra(AdhanOverlayService.EXTRA_PRAYER_INDEX, prayerIndex)
                            putExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, playSound)
                            putExtra(AdhanOverlayService.EXTRA_PLAY_DUAA, playDuaa)
                            putExtra(AdhanOverlayService.EXTRA_VOICE_NAME, voiceName)
                            putExtra(AdhanOverlayService.EXTRA_VOICE_PATH, voicePath)
                        }
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                applicationContext.startForegroundService(svc)
                            } else {
                                applicationContext.startService(svc)
                            }
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "consumePendingAdhan" -> {
                        val open = intent?.getBooleanExtra("open_adhan", false) ?: false
                        if (open) {
                            val name = intent?.getStringExtra("prayer_name") ?: "الصلاة"
                            val idx = intent?.getIntExtra("prayer_index", -1) ?: -1
                            intent?.removeExtra("open_adhan")
                            result.success(mapOf("prayerName" to name, "prayerIndex" to idx))
                        } else {
                            result.success(null)
                        }
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        val pm = applicationContext.getSystemService(Context.POWER_SERVICE) as PowerManager
                        val ignoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            pm.isIgnoringBatteryOptimizations(packageName)
                        } else {
                            true
                        }
                        result.success(ignoring)
                    }
                    "openBatteryOptimizationSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

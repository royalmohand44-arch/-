package app.mr1.taaa

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat

/**
 * Single authoritative receiver at exact prayer timestamps:
 * - When "Display over other apps" is granted: cancels any stale prayer
 *   notification and launches the full-screen living [AdhanOverlayService]
 *   with zero duplicate banners or double audio.
 * - When overlay permission is NOT granted: shows a single fallback alarm
 *   notification so the user never misses a prayer call.
 */
class AdhanOverlayReceiver : BroadcastReceiver() {
    companion object {
        private const val REQ_BASE = 8100
        private const val MAX_ALARMS = 16
        private const val FALLBACK_CHANNEL_ID = "taaa_azan_channel_v2"

        fun scheduleAlarms(
            context: Context,
            items: List<Map<String, Any>>
        ) {
            cancelAll(context)
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()

            items.take(MAX_ALARMS).forEachIndexed { idx, item ->
                val triggerAt = (item["timestampMs"] as? Number)?.toLong() ?: return@forEachIndexed
                if (triggerAt <= now + 5000L) return@forEachIndexed
                val prayerName = (item["prayerName"] as? String) ?: "الصلاة"
                val prayerIndex = (item["prayerIndex"] as? Number)?.toInt() ?: -1
                val playSound = (item["playSound"] as? Boolean) ?: true
                val voiceName = (item["voiceName"] as? String) ?: ""

                val intent = Intent(context, AdhanOverlayReceiver::class.java).apply {
                    putExtra(AdhanOverlayService.EXTRA_PRAYER_NAME, prayerName)
                    putExtra(AdhanOverlayService.EXTRA_PRAYER_INDEX, prayerIndex)
                    putExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, playSound)
                    putExtra(AdhanOverlayService.EXTRA_VOICE_NAME, voiceName)
                }
                val pi = PendingIntent.getBroadcast(
                    context,
                    REQ_BASE + idx,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                    } else {
                        am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                    }
                } catch (_: Exception) {}
            }
        }

        fun cancelAll(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (idx in 0 until MAX_ALARMS) {
                val intent = Intent(context, AdhanOverlayReceiver::class.java)
                val pi = PendingIntent.getBroadcast(
                    context,
                    REQ_BASE + idx,
                    intent,
                    PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
                )
                if (pi != null) {
                    am.cancel(pi)
                    pi.cancel()
                }
            }
        }

        /** Clears any competing prayer notifications so only the live overlay is shown. */
        fun cancelCompetingPrayerNotifications(context: Context) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            for (id in 999..1099) nm.cancel(id)
            for (id in 2000..2099) nm.cancel(id)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val prayerName = intent.getStringExtra(AdhanOverlayService.EXTRA_PRAYER_NAME) ?: "الصلاة"
        val prayerIndex = intent.getIntExtra(AdhanOverlayService.EXTRA_PRAYER_INDEX, -1)
        val playSound = intent.getBooleanExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, true)
        val voiceName = intent.getStringExtra(AdhanOverlayService.EXTRA_VOICE_NAME) ?: ""

        val canOverlay = Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)
        if (!canOverlay) {
            // Safe fallback: one clean notification only (no duplicate)
            cancelCompetingPrayerNotifications(context)
            val openApp = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra("open_adhan", true)
                putExtra("prayer_name", prayerName)
                putExtra("prayer_index", prayerIndex)
            }
            val pi = PendingIntent.getActivity(
                context,
                9100,
                openApp,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val notif = NotificationCompat.Builder(context, FALLBACK_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("حان وقت صلاة $prayerName")
                .setContentText("حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ")
                .setContentIntent(pi)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setAutoCancel(true)
                .build()
            nm.notify(1000 + if (prayerIndex >= 0) prayerIndex else 0, notif)
            return
        }

        // Remove any other prayer notification before displaying the full-screen live overlay
        cancelCompetingPrayerNotifications(context)

        val serviceIntent = Intent(context, AdhanOverlayService::class.java).apply {
            action = AdhanOverlayService.ACTION_SHOW
            putExtra(AdhanOverlayService.EXTRA_PRAYER_NAME, prayerName)
            putExtra(AdhanOverlayService.EXTRA_PRAYER_INDEX, prayerIndex)
            putExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, playSound)
            putExtra(AdhanOverlayService.EXTRA_VOICE_NAME, voiceName)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } catch (_: Exception) {}
    }
}

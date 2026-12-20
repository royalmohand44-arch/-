package app.mr1.taaa

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings

/**
 * Fires at exact prayer timestamps to start AdhanOverlayService over other apps.
 */
class AdhanOverlayReceiver : BroadcastReceiver() {
    companion object {
        private const val REQ_BASE = 8100
        private const val MAX_ALARMS = 16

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
                val playSound = (item["playSound"] as? Boolean) ?: true

                val intent = Intent(context, AdhanOverlayReceiver::class.java).apply {
                    putExtra(AdhanOverlayService.EXTRA_PRAYER_NAME, prayerName)
                    putExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, playSound)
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
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(context)) {
            return
        }
        val prayerName = intent.getStringExtra(AdhanOverlayService.EXTRA_PRAYER_NAME) ?: "الصلاة"
        val playSound = intent.getBooleanExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, true)
        val serviceIntent = Intent(context, AdhanOverlayService::class.java).apply {
            action = AdhanOverlayService.ACTION_SHOW
            putExtra(AdhanOverlayService.EXTRA_PRAYER_NAME, prayerName)
            putExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, playSound)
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

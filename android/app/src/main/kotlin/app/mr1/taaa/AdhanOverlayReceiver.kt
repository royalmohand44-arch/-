package app.mr1.taaa

import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.TimeZone

/**
 * Single authoritative receiver at exact prayer timestamps when the native
 * full-screen overlay is active:
 * - Persists scheduled overlay alarms (without touching flutter_local_notifications)
 *   in SharedPreferences so BOOT_COMPLETED / MY_PACKAGE_REPLACED can reschedule
 *   future alarms cleanly while respecting timezone & overlay permission state.
 * - Deduplicates repeated broadcasts and prevents duplicate AlarmManager entries.
 * - When "Display over other apps" is granted: cancels competing exact-prayer
 *   notifications only (999, 1000..1099, 2000..2099 — never pre-prayer 3000+ or
 *   fasting 4000+) and launches [AdhanOverlayService] exclusively.
 * - When overlay permission is NOT granted at fire time (e.g. revoked after
 *   scheduling): posts a single fallback notification using a deterministic
 *   (epochDay, prayerIndex) ID and strictly respects [EXTRA_PLAY_SOUND] by
 *   routing muted alerts to the silent channel.
 */
class AdhanOverlayReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_OVERLAY_ALARM = "app.mr1.taaa.ACTION_ADHAN_OVERLAY_ALARM"
        const val EXTRA_EPOCH_DAY = "epoch_day"

        private const val REQ_BASE = 8100
        private const val MAX_ALARMS = 16
        private const val DEDUP_WINDOW_MS = 90_000L

        private const val FALLBACK_SOUND_CHANNEL_ID = "taaa_azan_channel_v2"
        private const val FALLBACK_SILENT_CHANNEL_ID = "taaa_azan_silent_v2"
        private const val FALLBACK_SOUND_CHANNEL_NAME = "تنبيهات الأذان"
        private const val FALLBACK_SILENT_CHANNEL_NAME = "تنبيهات الصلاة (صامت)"

        private const val PREFS_NAME = "taaa_overlay_alarms"
        private const val KEY_ALERTS_ENABLED = "alerts_enabled"
        private const val KEY_OVERLAY_ACTIVE = "overlay_active"
        private const val KEY_ALARMS_JSON = "alarms_json"
        private const val KEY_TZ_ID = "tz_id"
        private const val KEY_TZ_OFFSET_MS = "tz_offset_ms"
        private const val KEY_LAST_FIRED_MAP = "last_fired_map"

        private const val ACTION_QUICKBOOT = "android.intent.action.QUICKBOOT_POWERON"
        private const val ACTION_HTC_QUICKBOOT = "com.htc.intent.action.QUICKBOOT_POWERON"

        private data class PersistedAlarm(
            val timestampMs: Long,
            val prayerName: String,
            val prayerIndex: Int,
            val epochDay: Long,
            val playSound: Boolean,
            val playDuaa: Boolean,
            val voiceName: String,
            val voicePath: String
        )

        /** Exact deterministic ID shared with lib/services/notification_service.dart (1000..1069). */
        fun prayerNotificationId(epochDay: Long, prayerIndex: Int): Int {
            val safeDay = (((epochDay % 7L) + 7L) % 7L).toInt()
            val safePrayer = if (prayerIndex in 0..9) prayerIndex else 0
            return 1000 + safeDay * 10 + safePrayer
        }

        private fun localEpochDay(timestampMs: Long): Long {
            val cal = Calendar.getInstance().apply { timeInMillis = timestampMs }
            val utc = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
                clear()
                set(cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH))
            }
            return utc.timeInMillis / 86_400_000L
        }

        private fun canDrawOverlays(context: Context): Boolean =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)

        private fun prefs(context: Context) =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        /**
         * Replaces all AlarmManager entries owned by [AdhanOverlayReceiver] and persists
         * the deduplicated future alarm set for reboot/update recovery.
         * Never touches flutter_local_notifications alarms or notifications.
         */
        fun scheduleAlarms(
            context: Context,
            items: List<Map<String, Any>>
        ) {
            cancelPendingIntentsOnly(context)
            val now = System.currentTimeMillis()
            val seenKeys = mutableSetOf<String>()
            val cleaned = mutableListOf<PersistedAlarm>()
            for (item in items) {
                val triggerAt = (item["timestampMs"] as? Number)?.toLong() ?: continue
                if (triggerAt <= now + 5_000L) continue
                val prayerName = (item["prayerName"] as? String) ?: "الصلاة"
                val prayerIndex = (item["prayerIndex"] as? Number)?.toInt() ?: -1
                val epochDay = (item["epochDay"] as? Number)?.toLong() ?: localEpochDay(triggerAt)
                val playSound = (item["playSound"] as? Boolean) ?: true
                val playDuaa = (item["playDuaa"] as? Boolean) ?: true
                val voiceName = (item["voiceName"] as? String) ?: ""
                val voicePath = (item["voicePath"] as? String) ?: ""

                val key = "${epochDay}_${prayerIndex}"
                if (!seenKeys.add(key)) continue
                cleaned.add(
                    PersistedAlarm(
                        timestampMs = triggerAt,
                        prayerName = prayerName,
                        prayerIndex = prayerIndex,
                        epochDay = epochDay,
                        playSound = playSound,
                        playDuaa = playDuaa,
                        voiceName = voiceName,
                        voicePath = voicePath
                    )
                )
            }

            cleaned.sortBy { it.timestampMs }
            val futureInventory = cleaned

            val tz = TimeZone.getDefault()
            val json = serializeAlarms(futureInventory)
            prefs(context).edit()
                .putBoolean(KEY_ALERTS_ENABLED, true)
                .putBoolean(KEY_OVERLAY_ACTIVE, futureInventory.isNotEmpty())
                .putString(KEY_ALARMS_JSON, json)
                .putString(KEY_TZ_ID, tz.id)
                .putInt(KEY_TZ_OFFSET_MS, tz.getOffset(now))
                .apply()

            if (futureInventory.isEmpty()) return
            registerAlarms(context, futureInventory.take(MAX_ALARMS))
        }

        /**
         * Cancels all AlarmManager entries owned by [AdhanOverlayReceiver] and clears
         * persisted overlay alarm data. Never affects local notifications.
         */
        fun cancelAll(context: Context) {
            cancelPendingIntentsOnly(context)
            prefs(context).edit()
                .putBoolean(KEY_OVERLAY_ACTIVE, false)
                .remove(KEY_ALARMS_JSON)
                .remove(KEY_TZ_ID)
                .remove(KEY_TZ_OFFSET_MS)
                .apply()
        }

        private fun cancelPendingIntentsOnly(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (idx in 0 until MAX_ALARMS) {
                val intent = Intent(context, AdhanOverlayReceiver::class.java).apply {
                    action = ACTION_OVERLAY_ALARM
                }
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
                // Also clean up any legacy intent created without explicit action
                val legacyIntent = Intent(context, AdhanOverlayReceiver::class.java)
                val legacyPi = PendingIntent.getBroadcast(
                    context,
                    REQ_BASE + idx,
                    legacyIntent,
                    PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
                )
                if (legacyPi != null) {
                    am.cancel(legacyPi)
                    legacyPi.cancel()
                }
            }
        }

        private fun registerAlarms(context: Context, alarms: List<PersistedAlarm>) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()
            alarms.take(MAX_ALARMS).forEachIndexed { idx, alarm ->
                if (alarm.timestampMs <= now + 5_000L) return@forEachIndexed
                val intent = Intent(context, AdhanOverlayReceiver::class.java).apply {
                    action = ACTION_OVERLAY_ALARM
                    putExtra(AdhanOverlayService.EXTRA_PRAYER_NAME, alarm.prayerName)
                    putExtra(AdhanOverlayService.EXTRA_PRAYER_INDEX, alarm.prayerIndex)
                    putExtra(EXTRA_EPOCH_DAY, alarm.epochDay)
                    putExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, alarm.playSound)
                    putExtra(AdhanOverlayService.EXTRA_PLAY_DUAA, alarm.playDuaa)
                    putExtra(AdhanOverlayService.EXTRA_VOICE_NAME, alarm.voiceName)
                    putExtra(AdhanOverlayService.EXTRA_VOICE_PATH, alarm.voicePath)
                }
                val pi = PendingIntent.getBroadcast(
                    context,
                    REQ_BASE + idx,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, alarm.timestampMs, pi)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, alarm.timestampMs, pi)
                    } else {
                        am.setExact(AlarmManager.RTC_WAKEUP, alarm.timestampMs, pi)
                    }
                } catch (_: Exception) {}
            }
        }

        private fun reschedulePersistedAlarms(context: Context, isTimezoneChanged: Boolean) {
            val p = prefs(context)
            val alertsEnabled = p.getBoolean(KEY_ALERTS_ENABLED, false)
            val overlayActive = p.getBoolean(KEY_OVERLAY_ACTIVE, false)
            if (!alertsEnabled || !overlayActive) {
                cancelPendingIntentsOnly(context)
                return
            }

            val now = System.currentTimeMillis()
            val tz = TimeZone.getDefault()
            val savedTzId = p.getString(KEY_TZ_ID, null)
            val savedTzOffset = p.getInt(KEY_TZ_OFFSET_MS, Int.MIN_VALUE)
            val timezoneMismatch =
                (savedTzId != null && savedTzId != tz.id) ||
                (savedTzOffset != Int.MIN_VALUE && savedTzOffset != tz.getOffset(now))

            if (isTimezoneChanged || timezoneMismatch) {
                // Timezone changed while app was closed: avoid ringing at stale local clock.
                // Fresh prayer times will be recalculated and rescheduled on next app open.
                cancelAll(context)
                return
            }

            val rawJson = p.getString(KEY_ALARMS_JSON, null) ?: return
            val all = deserializeAlarms(rawJson)
            val seenKeys = mutableSetOf<String>()
            val future = all
                .filter { it.timestampMs > now + 5_000L }
                .sortedBy { it.timestampMs }
                .filter { seenKeys.add("${it.epochDay}_${it.prayerIndex}") }

            cancelPendingIntentsOnly(context)
            if (future.isEmpty()) {
                p.edit()
                    .putBoolean(KEY_OVERLAY_ACTIVE, false)
                    .remove(KEY_ALARMS_JSON)
                    .apply()
                return
            }

            // Persist pruned future-only set
            p.edit()
                .putString(KEY_ALARMS_JSON, serializeAlarms(future))
                .apply()

            registerAlarms(context, future.take(MAX_ALARMS))
        }

        private fun serializeAlarms(alarms: List<PersistedAlarm>): String {
            val arr = JSONArray()
            for (a in alarms) {
                arr.put(
                    JSONObject().apply {
                        put("timestampMs", a.timestampMs)
                        put("prayerName", a.prayerName)
                        put("prayerIndex", a.prayerIndex)
                        put("epochDay", a.epochDay)
                        put("playSound", a.playSound)
                        put("playDuaa", a.playDuaa)
                        put("voiceName", a.voiceName)
                        put("voicePath", a.voicePath)
                    }
                )
            }
            return arr.toString()
        }

        private fun deserializeAlarms(raw: String): List<PersistedAlarm> {
            val out = mutableListOf<PersistedAlarm>()
            try {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val ts = obj.optLong("timestampMs", -1L)
                    if (ts <= 0L) continue
                    val pIdx = obj.optInt("prayerIndex", -1)
                    val epDay = if (obj.has("epochDay")) obj.optLong("epochDay") else localEpochDay(ts)
                    out.add(
                        PersistedAlarm(
                            timestampMs = ts,
                            prayerName = obj.optString("prayerName", "الصلاة"),
                            prayerIndex = pIdx,
                            epochDay = epDay,
                            playSound = obj.optBoolean("playSound", true),
                            playDuaa = obj.optBoolean("playDuaa", true),
                            voiceName = obj.optString("voiceName", ""),
                            voicePath = obj.optString("voicePath", "")
                        )
                    )
                }
            } catch (_: Exception) {}
            return out
        }

        /** Returns true if this exact (epochDay, prayerIndex) already fired very recently. */
        private fun shouldSuppressDuplicateFire(
            context: Context,
            epochDay: Long,
            prayerIndex: Int,
            now: Long
        ): Boolean {
            val p = prefs(context)
            val raw = p.getString(KEY_LAST_FIRED_MAP, "{}") ?: "{}"
            val map = try {
                JSONObject(raw)
            } catch (_: Exception) {
                JSONObject()
            }

            val dedupKey = "${epochDay}_${prayerIndex}"
            val lastTs = map.optLong(dedupKey, 0L)
            if (lastTs > 0L && (now - lastTs) in 0L..DEDUP_WINDOW_MS) {
                return true
            }

            // Record fire time and prune entries older than 3 days
            val pruned = JSONObject()
            val keys = map.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val v = map.optLong(k, 0L)
                if (now - v < 3L * 86_400_000L) {
                    pruned.put(k, v)
                }
            }
            pruned.put(dedupKey, now)
            p.edit().putString(KEY_LAST_FIRED_MAP, pruned.toString()).apply()
            return false
        }

        /** Clears only competing exact-prayer notifications (never pre-prayer 3000+ or fasting 4000+). */
        fun cancelCompetingPrayerNotifications(context: Context) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(999)
            for (id in 1000..1099) nm.cancel(id)
            for (id in 2000..2099) nm.cancel(id)
        }

        private fun postFallbackNotification(
            context: Context,
            prayerName: String,
            epochDay: Long,
            prayerIndex: Int,
            playSound: Boolean
        ) {
            val channelId = ensureFallbackChannel(context, playSound)
            val notificationId = prayerNotificationId(epochDay, prayerIndex)
            val launch = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra("open_adhan", true)
                putExtra("prayer_name", prayerName)
                putExtra("prayer_index", prayerIndex)
            }
            val pending = PendingIntent.getActivity(
                context,
                notificationId,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val builder = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("حان وقت صلاة $prayerName")
                .setContentText("حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ")
                .setContentIntent(pending)
                .setPriority(if (playSound) NotificationCompat.PRIORITY_MAX else NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setAutoCancel(true)
            if (!playSound) builder.setSilent(true).setSound(null)
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.notify(notificationId, builder.build())
        }

        private fun ensureFallbackChannel(context: Context, playSound: Boolean): String {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channelId = if (playSound) FALLBACK_SOUND_CHANNEL_ID else FALLBACK_SILENT_CHANNEL_ID
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm.getNotificationChannel(channelId) == null) {
                val channel = if (playSound) {
                    val soundUri = Uri.parse("android.resource://${context.packageName}/raw/azan")
                    val audioAttrs = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                    NotificationChannel(
                        FALLBACK_SOUND_CHANNEL_ID,
                        FALLBACK_SOUND_CHANNEL_NAME,
                        NotificationManager.IMPORTANCE_MAX
                    ).apply {
                        description = "تنبيهات مواقيت الصلاة بصوت الأذان"
                        setSound(soundUri, audioAttrs)
                        enableVibration(true)
                    }
                } else {
                    NotificationChannel(
                        FALLBACK_SILENT_CHANNEL_ID,
                        FALLBACK_SILENT_CHANNEL_NAME,
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "تنبيهات مواقيت الصلاة بدون صوت"
                        setSound(null, null)
                        enableVibration(true)
                    }
                }
                nm.createNotificationChannel(channel)
            }
            return channelId
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            ACTION_QUICKBOOT,
            ACTION_HTC_QUICKBOOT -> {
                reschedulePersistedAlarms(context, isTimezoneChanged = false)
                return
            }
            Intent.ACTION_TIMEZONE_CHANGED -> {
                reschedulePersistedAlarms(context, isTimezoneChanged = true)
                return
            }
            Intent.ACTION_TIME_CHANGED -> {
                // Keep future alarms aligned after NTP/clock adjustment; clear if TZ offset drifted.
                reschedulePersistedAlarms(context, isTimezoneChanged = false)
                return
            }
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                    alarmManager.canScheduleExactAlarms()
                ) {
                    reschedulePersistedAlarms(context, isTimezoneChanged = false)
                }
                return
            }
        }

        val now = System.currentTimeMillis()
        val prayerName = intent.getStringExtra(AdhanOverlayService.EXTRA_PRAYER_NAME) ?: "الصلاة"
        val prayerIndex = intent.getIntExtra(AdhanOverlayService.EXTRA_PRAYER_INDEX, -1)
        val epochDay = if (intent.hasExtra(EXTRA_EPOCH_DAY)) {
            intent.getLongExtra(EXTRA_EPOCH_DAY, localEpochDay(now))
        } else {
            localEpochDay(now)
        }
        val playSound = intent.getBooleanExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, true)
        val playDuaa = intent.getBooleanExtra(AdhanOverlayService.EXTRA_PLAY_DUAA, true)
        val voiceName = intent.getStringExtra(AdhanOverlayService.EXTRA_VOICE_NAME) ?: ""
        val voicePath = intent.getStringExtra(AdhanOverlayService.EXTRA_VOICE_PATH) ?: ""

        // Ignore duplicate broadcasts for the same prayer within 90 seconds
        if (shouldSuppressDuplicateFire(context, epochDay, prayerIndex, now)) {
            reschedulePersistedAlarms(context, isTimezoneChanged = false)
            return
        }

        // Exclusive overlay path: clear competing exact-prayer notifications only
        cancelCompetingPrayerNotifications(context)

        // Check whether the device is locked or the screen is off.
        // On Android 10–15, SYSTEM_ALERT_WINDOW cannot appear reliably above a secure
        // lockscreen or wake a sleeping display; use USE_FULL_SCREEN_INTENT -> AdhanActivity!
        val km = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val isLockedOrOff = km.isKeyguardLocked || !pm.isInteractive

        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val canUseFullScreenIntent =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
                notificationManager.canUseFullScreenIntent()

        if (isLockedOrOff && canUseFullScreenIntent) {
            try {
                @Suppress("DEPRECATION")
                val wl = pm.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                    "taaa:adhan_wake"
                )
                wl.acquire(10_000L)
            } catch (_: Exception) {}

            val channelId = ensureFallbackChannel(context, playSound = false)
            val activityIntent = Intent(context, AdhanActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
                putExtra(AdhanActivity.EXTRA_PRAYER_NAME, prayerName)
                putExtra(AdhanActivity.EXTRA_PRAYER_INDEX, prayerIndex)
                putExtra(AdhanActivity.EXTRA_PLAY_SOUND, playSound)
                putExtra(AdhanActivity.EXTRA_PLAY_DUAA, playDuaa)
                putExtra(AdhanActivity.EXTRA_VOICE_NAME, voiceName)
                putExtra(AdhanActivity.EXTRA_VOICE_PATH, voicePath)
            }
            val fullScreenPi = PendingIntent.getActivity(
                context,
                AdhanActivity.LOCKSCREEN_NOTIF_ID,
                activityIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val notif = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("حان وقت صلاة $prayerName")
                .setContentText("حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ")
                .setColor(Color.parseColor("#24262B"))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setSilent(true)
                .setAutoCancel(true)
                .setContentIntent(fullScreenPi)
                .setFullScreenIntent(fullScreenPi, true)
                .build()
            nm.notify(AdhanActivity.LOCKSCREEN_NOTIF_ID, notif)
            reschedulePersistedAlarms(context, isTimezoneChanged = false)
            return
        }

        // If Android denied exact-alarm access, an inexact receiver should not
        // attempt to launch a background foreground-service. Fall back to a
        // normal audible notification instead.
        val canScheduleExactAlarms =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager)
                    .canScheduleExactAlarms()
        if (!canScheduleExactAlarms) {
            postFallbackNotification(context, prayerName, epochDay, prayerIndex, playSound)
            reschedulePersistedAlarms(context, isTimezoneChanged = false)
            return
        }

        val serviceIntent = Intent(context, AdhanOverlayService::class.java).apply {
            this.action = AdhanOverlayService.ACTION_SHOW
            putExtra(AdhanOverlayService.EXTRA_PRAYER_NAME, prayerName)
            putExtra(AdhanOverlayService.EXTRA_PRAYER_INDEX, prayerIndex)
            putExtra(AdhanOverlayService.EXTRA_PLAY_SOUND, playSound)
            putExtra(AdhanOverlayService.EXTRA_PLAY_DUAA, playDuaa)
            putExtra(AdhanOverlayService.EXTRA_VOICE_NAME, voiceName)
            putExtra(AdhanOverlayService.EXTRA_VOICE_PATH, voicePath)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } catch (_: Exception) {
            postFallbackNotification(context, prayerName, epochDay, prayerIndex, playSound)
        }
        reschedulePersistedAlarms(context, isTimezoneChanged = false)
    }
}

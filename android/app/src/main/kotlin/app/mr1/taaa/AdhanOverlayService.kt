package app.mr1.taaa

import android.animation.ObjectAnimator
import android.animation.PropertyValuesHolder
import android.animation.ValueAnimator
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.AccelerateDecelerateInterpolator
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.sin
import kotlin.random.Random

/**
 * Full-screen native Android SYSTEM_ALERT_WINDOW overlay crafted to mirror
 * the in-app Flutter [AdhanOverlayScreen] preview identically:
 * - Ken Burns breathing & gently drifting Day/Night photo backdrop
 * - Twinkling starlight (night) / warm golden dust motes (day)
 * - Vector golden mosque dome emblem inside 3 breathing radial aura rings
 * - Royal `Elgharib-5 Prayers` Thuluth calligraphy with golden glow
 * - Authentic `UthmanicHafs` calligraphy for Hayya ala al-Salah & Adhan Duaa
 * - Live animated equalizer bars + honest bundled audio label (plays R.raw.azan)
 * - Silent low-importance foreground channel + cancels competing notifications
 *   so NO other notification banners or double sounds interrupt the Adhan
 */
class AdhanOverlayService : Service() {
    companion object {
        const val ACTION_SHOW = "app.mr1.taaa.ACTION_SHOW_ADHAN_OVERLAY"
        const val ACTION_STOP = "app.mr1.taaa.ACTION_STOP_ADHAN_OVERLAY"
        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_PRAYER_INDEX = "prayer_index"
        const val EXTRA_PLAY_SOUND = "play_sound"
        const val EXTRA_VOICE_NAME = "voice_name"
        private const val CHANNEL_ID = "taaa_overlay_silent_fg_v2"
        private const val NOTIF_ID = 7744
    }

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var mediaPlayer: MediaPlayer? = null
    private var isAudioPlaying = false
    private val animators = mutableListOf<ValueAnimator>()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val autoDismissRunnable = Runnable { stopAndCleanUp() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopAndCleanUp()
            return START_NOT_STICKY
        }

        val prayerName = intent?.getStringExtra(EXTRA_PRAYER_NAME) ?: "الصلاة"
        val prayerIndex = intent?.getIntExtra(EXTRA_PRAYER_INDEX, -1) ?: -1
        val playSound = intent?.getBooleanExtra(EXTRA_PLAY_SOUND, true) ?: true
        val voiceName = intent?.getStringExtra(EXTRA_VOICE_NAME) ?: ""

        // Cancel any competing prayer notification banners immediately
        AdhanOverlayReceiver.cancelCompetingPrayerNotifications(this)

        startForeground(NOTIF_ID, buildSilentForegroundNotification(prayerName, prayerIndex))
        showOverlayIfAllowed(prayerName, prayerIndex, voiceName)
        if (playSound) {
            playAzanSound()
        }

        // Safety auto-dismiss after 4 minutes max
        mainHandler.removeCallbacks(autoDismissRunnable)
        mainHandler.postDelayed(autoDismissRunnable, 4 * 60 * 1000L)

        return START_NOT_STICKY
    }

    private fun buildSilentForegroundNotification(
        prayerName: String,
        prayerIndex: Int
    ): Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            // Remove old noisy overlay channel if present
            nm.deleteNotificationChannel("taaa_overlay_service_v1")
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_ID,
                        "شاشة الأذان",
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        description = "خدمة عرض شاشة الأذان الكاملة (صامتة لمنع الإشعارات المكررة)"
                        setSound(null, null)
                        enableVibration(false)
                        setShowBadge(false)
                    }
                )
            }
        }

        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("open_adhan", true)
            putExtra("prayer_name", prayerName)
            putExtra("prayer_index", prayerIndex)
        }
        val openPending = PendingIntent.getActivity(
            this,
            0,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(this, AdhanOverlayService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("حان وقت صلاة $prayerName")
            .setContentText("اضغط لإيقاف الأذان")
            .setContentIntent(openPending)
            .addAction(0, "إيقاف الأذان", stopPending)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .setOngoing(true)
            .build()
    }

    private fun dp(value: Int): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        value.toFloat(),
        resources.displayMetrics
    ).toInt()

    private fun isNightPrayer(name: String, index: Int): Boolean {
        if (index == 0 || index == 4 || index == 5) return true
        return name.contains("الفجر") || name.contains("المغرب") || name.contains("العشاء")
    }

    /** Exact verified glyph map for Elgharib-5 Prayers.ttf */
    private fun prayerGlyph(name: String, index: Int): String? = when (index) {
        0 -> "1"
        2 -> "2"
        3 -> "3"
        4 -> "4"
        5 -> "5"
        else -> when {
            name.contains("الفجر") -> "1"
            name.contains("الظهر") -> "2"
            name.contains("العصر") -> "3"
            name.contains("المغرب") -> "4"
            name.contains("العشاء") -> "5"
            else -> null
        }
    }

    private fun loadTypeface(path: String): Typeface? {
        return try {
            Typeface.createFromAsset(assets, path)
        } catch (_: Exception) {
            null
        }
    }

    private fun cancelAnimators() {
        animators.forEach {
            try {
                it.cancel()
            } catch (_: Exception) {}
        }
        animators.clear()
    }

    private fun showOverlayIfAllowed(
        prayerName: String,
        prayerIndex: Int,
        voiceName: String
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            return
        }
        removeOverlayView()

        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        windowManager = wm

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.CENTER
        }

        val night = isNightPrayer(prayerName, prayerIndex)
        val glyph = prayerGlyph(prayerName, prayerIndex)
        val calligraphyTf = loadTypeface("fonts/elgharib_5_prayers.ttf")
        val uthmanicTf = loadTypeface("fonts/uthmanic_hafs.otf")
        val timeText = SimpleDateFormat("hh:mm a", Locale("ar")).format(Date())
        val dateText = SimpleDateFormat("EEEE، d MMMM", Locale("ar")).format(Date())

        val root = FrameLayout(this).apply {
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setBackgroundColor(Color.parseColor("#031410"))
        }

        // 1. Living Ken Burns day/night backdrop
        val bgImage = ImageView(this).apply {
            setImageResource(if (night) R.drawable.adhan_night else R.drawable.adhan_day)
            scaleType = ImageView.ScaleType.CENTER_CROP
        }
        root.addView(
            bgImage,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )
        ObjectAnimator.ofPropertyValuesHolder(
            bgImage,
            PropertyValuesHolder.ofFloat(View.SCALE_X, 1.0f, 1.085f),
            PropertyValuesHolder.ofFloat(View.SCALE_Y, 1.0f, 1.085f),
            PropertyValuesHolder.ofFloat(View.TRANSLATION_Y, -10f, 10f)
        ).apply {
            duration = 12000L
            repeatCount = ValueAnimator.INFINITE
            repeatMode = ValueAnimator.REVERSE
            interpolator = AccelerateDecelerateInterpolator()
            start()
            animators.add(this)
        }

        // 2. Rich atmospheric emerald gradient scrim (identical to preview)
        val scrim = View(this).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                if (night) {
                    intArrayOf(
                        Color.parseColor("#BB030C18"),
                        Color.parseColor("#66041B19"),
                        Color.parseColor("#99041D17"),
                        Color.parseColor("#EE031410")
                    )
                } else {
                    intArrayOf(
                        Color.parseColor("#9906211A"),
                        Color.parseColor("#44041F18"),
                        Color.parseColor("#99042119"),
                        Color.parseColor("#EE031410")
                    )
                }
            )
        }
        root.addView(
            scrim,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )

        // 3. Twinkling starlight / golden dust motes matching Flutter preview
        val motesView = LightMotesView(this, night, seed = prayerIndex * 97 + 41)
        root.addView(
            motesView,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )
        ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 12000L
            repeatCount = ValueAnimator.INFINITE
            repeatMode = ValueAnimator.REVERSE
            addUpdateListener { motesView.setProgress(it.animatedValue as Float) }
            start()
            animators.add(this)
        }

        // 4. Foreground living Adhan layout
        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(22), dp(50), dp(22), dp(36))
        }

        // Top bar: pill badge + close button
        val topRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val topBadge = TextView(this).apply {
            text = (if (night) "☽  " else "☀  ") + "طاعة • نداء الصلاة"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(15), dp(7), dp(15), dp(7))
            background = GradientDrawable().apply {
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#4D000000"))
                setStroke(dp(1), Color.parseColor("#73EFC87B"))
            }
        }
        val closeBtn = TextView(this).apply {
            text = "✕"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#59000000"))
            }
            setOnClickListener { stopAndCleanUp() }
        }
        topRow.addView(topBadge)
        topRow.addView(View(this), LinearLayout.LayoutParams(0, 0, 1f))
        topRow.addView(closeBtn, LinearLayout.LayoutParams(dp(40), dp(40)))
        content.addView(
            topRow,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        content.addView(View(this), LinearLayout.LayoutParams(0, 0, 1f))

        // 3 breathing golden aura rings + vector mosque emblem (NO emoji!)
        val auraWrap = FrameLayout(this)
        val rings = List(3) {
            View(this).apply {
                background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(Color.TRANSPARENT)
                    setStroke(dp(2), Color.parseColor("#8CEFC87B"))
                }
            }
        }
        rings.forEach {
            auraWrap.addView(it, FrameLayout.LayoutParams(dp(72), dp(72), Gravity.CENTER))
        }
        val core = FrameLayout(this).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.TR_BL,
                intArrayOf(Color.parseColor("#0E6A55"), Color.parseColor("#043027"))
            ).apply {
                shape = GradientDrawable.OVAL
                setStroke(dp(2), Color.parseColor("#EFC87B"))
            }
            addView(
                MosqueEmblemView(this@AdhanOverlayService),
                FrameLayout.LayoutParams(dp(36), dp(36), Gravity.CENTER)
            )
        }
        auraWrap.addView(core, FrameLayout.LayoutParams(dp(72), dp(72), Gravity.CENTER))
        content.addView(auraWrap, LinearLayout.LayoutParams(dp(136), dp(136)))

        rings.forEachIndexed { idx, view ->
            ObjectAnimator.ofPropertyValuesHolder(
                view,
                PropertyValuesHolder.ofFloat(View.SCALE_X, 0.92f, 1.85f),
                PropertyValuesHolder.ofFloat(View.SCALE_Y, 0.92f, 1.85f),
                PropertyValuesHolder.ofFloat(View.ALPHA, 0.65f, 0.0f)
            ).apply {
                duration = 2100L
                startDelay = (idx * 700L)
                repeatCount = ValueAnimator.INFINITE
                repeatMode = ValueAnimator.RESTART
                interpolator = AccelerateDecelerateInterpolator()
                start()
                animators.add(this)
            }
        }

        // Subtitle: حي على الصلاة (UthmanicHafs calligraphy)
        val hayya = TextView(this).apply {
            text = "حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ"
            setTextColor(Color.parseColor("#EFC87B"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 19f)
            typeface = uthmanicTf ?: Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, dp(14), 0, dp(8))
        }
        content.addView(hayya)

        // Prayer name in royal Elgharib-5 Prayers calligraphy font
        val title = TextView(this).apply {
            if (glyph != null && calligraphyTf != null) {
                text = glyph
                typeface = calligraphyTf
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 66f)
            } else {
                text = "صلاة $prayerName"
                typeface = Typeface.DEFAULT_BOLD
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 38f)
            }
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            setShadowLayer(22f, 0f, 4f, Color.parseColor("#99EFC87B"))
        }
        content.addView(title)

        // Time pill
        val timePill = TextView(this).apply {
            text = timeText
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(26), dp(9), dp(26), dp(9))
            background = GradientDrawable().apply {
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#24FFFFFF"))
                setStroke(dp(1), Color.parseColor("#8CEFC87B"))
            }
        }
        content.addView(
            timePill,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                topMargin = dp(12)
            }
        )

        // Date label
        val dateView = TextView(this).apply {
            text = dateText
            setTextColor(Color.parseColor("#CCFFFFFF"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, dp(8), 0, 0)
        }
        content.addView(dateView)

        // Sound-wave equalizer bars + Muezzin name
        val metaRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(0, dp(10), 0, dp(16))
        }
        for (i in 0..4) {
            val bar = View(this).apply {
                background = GradientDrawable().apply {
                    cornerRadius = dp(4).toFloat()
                    setColor(Color.parseColor("#EFC87B"))
                }
            }
            metaRow.addView(
                bar,
                LinearLayout.LayoutParams(dp(3), dp(17)).apply {
                    marginStart = dp(2)
                    marginEnd = dp(2)
                }
            )
            ObjectAnimator.ofFloat(bar, View.SCALE_Y, 0.30f, 1.0f).apply {
                duration = (420 + i * 85).toLong()
                startDelay = (i * 75).toLong()
                repeatCount = ValueAnimator.INFINITE
                repeatMode = ValueAnimator.REVERSE
                start()
                animators.add(this)
            }
        }
        // Native overlay currently plays the bundled R.raw.azan (Nasser Al-Qatami).
        // Never display another Muezzin's name unless that exact audio file is played.
        val voiceLabel = "  بصوت: ناصر القطامي (الأذان المدمج)"
        metaRow.addView(TextView(this).apply {
            text = voiceLabel
            setTextColor(Color.parseColor("#C7FFFFFF"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
            typeface = Typeface.DEFAULT_BOLD
        })
        content.addView(metaRow)

        // Glassmorphic Adhan Duaa card (UthmanicHafs calligraphy)
        val duaa = TextView(this).apply {
            text = "اللَّهُمَّ رَبَّ هَٰذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17.5f)
            typeface = uthmanicTf ?: Typeface.DEFAULT
            setLineSpacing(0f, 1.55f)
            gravity = Gravity.CENTER
            setPadding(dp(18), dp(14), dp(18), dp(14))
            background = GradientDrawable().apply {
                cornerRadius = dp(20).toFloat()
                setColor(Color.parseColor("#47000000"))
                setStroke(dp(1), Color.parseColor("#29FFFFFF"))
            }
        }
        content.addView(
            duaa,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        content.addView(View(this), LinearLayout.LayoutParams(0, 0, 1f))

        // Primary gold button: إيقاف الأذان وإغلاق
        val stopBtn = Button(this).apply {
            text = "إيقاف الأذان وإغلاق"
            setTextColor(Color.parseColor("#04261E"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.DEFAULT_BOLD
            isAllCaps = false
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(Color.parseColor("#F3D48E"), Color.parseColor("#D6A84E"))
            ).apply {
                cornerRadius = dp(999).toFloat()
            }
            setPadding(dp(24), dp(15), dp(24), dp(15))
            setOnClickListener { stopAndCleanUp() }
        }
        content.addView(
            stopBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        // Secondary buttons row: كتم الصوت / إعادة الأذان | الذهاب للصلاة
        val subRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }
        val muteBtn = Button(this).apply {
            text = "كتم الصوت"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            typeface = Typeface.DEFAULT_BOLD
            isAllCaps = false
            background = GradientDrawable().apply {
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#1AFFFFFF"))
                setStroke(dp(1), Color.parseColor("#4DFFFFFF"))
            }
            setPadding(dp(16), dp(13), dp(16), dp(13))
            setOnClickListener {
                if (isAudioPlaying) {
                    releasePlayer()
                    text = "إعادة الأذان"
                } else {
                    playAzanSound()
                    text = "كتم الصوت"
                }
            }
        }
        val openBtn = Button(this).apply {
            text = "الذهاب للصلاة"
            setTextColor(Color.parseColor("#EFC87B"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            typeface = Typeface.DEFAULT_BOLD
            isAllCaps = false
            background = GradientDrawable().apply {
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#40000000"))
                setStroke(dp(1), Color.parseColor("#73EFC87B"))
            }
            setPadding(dp(16), dp(13), dp(16), dp(13))
            setOnClickListener {
                val launch = Intent(this@AdhanOverlayService, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    putExtra("open_adhan", true)
                    putExtra("prayer_name", prayerName)
                    putExtra("prayer_index", prayerIndex)
                }
                startActivity(launch)
                stopAndCleanUp()
            }
        }
        subRow.addView(
            muteBtn,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(6)
            }
        )
        subRow.addView(
            openBtn,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginStart = dp(6)
            }
        )
        content.addView(
            subRow,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                topMargin = dp(12)
            }
        )

        root.addView(
            content,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )

        try {
            wm.addView(root, params)
            overlayView = root
        } catch (_: Exception) {
            cancelAnimators()
            overlayView = null
        }
    }

    private fun playAzanSound() {
        releasePlayer()
        try {
            val mp = MediaPlayer.create(this, R.raw.azan) ?: return
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            mp.setOnCompletionListener { stopAndCleanUp() }
            mp.setOnErrorListener { _, _, _ ->
                stopAndCleanUp()
                true
            }
            mediaPlayer = mp
            isAudioPlaying = true
            mp.start()
        } catch (_: Exception) {
            releasePlayer()
        }
    }

    private fun releasePlayer() {
        isAudioPlaying = false
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {}
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {}
        mediaPlayer = null
    }

    private fun removeOverlayView() {
        cancelAnimators()
        val v = overlayView ?: return
        try {
            windowManager?.removeView(v)
        } catch (_: Exception) {}
        overlayView = null
    }

    private fun stopAndCleanUp() {
        mainHandler.removeCallbacks(autoDismissRunnable)
        releasePlayer()
        removeOverlayView()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        mainHandler.removeCallbacks(autoDismissRunnable)
        releasePlayer()
        removeOverlayView()
        super.onDestroy()
    }
}

/** Crisp golden vector mosque dome & minaret emblem (replaces raw emoji). */
private class MosqueEmblemView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#EFC87B")
        style = Paint.Style.FILL
    }

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        // Base building
        canvas.drawRoundRect(RectF(w * 0.22f, h * 0.56f, w * 0.78f, h * 0.88f), 4f, 4f, paint)
        // Central dome
        val dome = Path().apply {
            moveTo(w * 0.28f, h * 0.56f)
            cubicTo(w * 0.28f, h * 0.26f, w * 0.50f, h * 0.20f, w * 0.50f, h * 0.14f)
            cubicTo(w * 0.50f, h * 0.20f, w * 0.72f, h * 0.26f, w * 0.72f, h * 0.56f)
            close()
        }
        canvas.drawPath(dome, paint)
        // Tiny left & right minarets
        canvas.drawRoundRect(RectF(w * 0.10f, h * 0.34f, w * 0.18f, h * 0.88f), 3f, 3f, paint)
        canvas.drawRoundRect(RectF(w * 0.82f, h * 0.34f, w * 0.90f, h * 0.88f), 3f, 3f, paint)
        // Doorway cutout
        val cut = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#043027") }
        val door = Path().apply {
            moveTo(w * 0.42f, h * 0.88f)
            lineTo(w * 0.42f, h * 0.70f)
            quadTo(w * 0.50f, h * 0.60f, w * 0.58f, h * 0.70f)
            lineTo(w * 0.58f, h * 0.88f)
            close()
        }
        canvas.drawPath(door, cut)
    }
}

/** Floating starlight (night) or warm golden dust motes (day) matching Flutter preview. */
private class LightMotesView(
    context: Context,
    private val isNight: Boolean,
    seed: Int
) : View(context) {
    private data class Mote(val x: Float, val y: Float, val size: Float, val phase: Float, val speed: Float)

    private val motes: List<Mote>
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var progress = 0f

    init {
        val rng = Random(seed)
        motes = List(26) {
            Mote(
                x = rng.nextFloat(),
                y = rng.nextFloat(),
                size = 2.6f + rng.nextFloat() * 5.2f,
                phase = rng.nextFloat() * 6.28318f,
                speed = 0.35f + rng.nextFloat() * 0.75f
            )
        }
    }

    fun setProgress(t: Float) {
        progress = t
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        val rgb = if (isNight) Color.parseColor("#FFF4D6") else Color.parseColor("#FFE18F")
        for (m in motes) {
            val twinkle = 0.35f + 0.65f * (0.5f + 0.5f * sin(progress * 12.566f * m.speed + m.phase))
            val alpha = (twinkle * (if (isNight) 0.62f else 0.38f) * 255).toInt().coerceIn(0, 255)
            paint.color = Color.argb(alpha, Color.red(rgb), Color.green(rgb), Color.blue(rgb))
            val dx = m.x * w
            var normY = (m.y - progress * 0.05f * m.speed) % 1f
            if (normY < 0f) normY += 1f
            val dy = normY * h * 0.72f
            canvas.drawCircle(dx, dy, m.size, paint)
        }
    }
}

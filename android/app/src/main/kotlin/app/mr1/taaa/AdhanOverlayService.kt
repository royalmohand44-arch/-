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
import android.graphics.Color
import android.graphics.PixelFormat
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

/**
 * Full-screen native Android SYSTEM_ALERT_WINDOW overlay service displaying:
 * - Authentic Day/Night photographic backdrop (`R.drawable.adhan_day` / `adhan_night`)
 * - Royal `Elgharib-5 Prayers` Thuluth calligraphy loaded from `assets/fonts/`
 * - Living animated golden aura rings & sound-wave equalizer bars
 * - Distinctive luxury gold/glass action buttons over all other apps
 */
class AdhanOverlayService : Service() {
    companion object {
        const val ACTION_SHOW = "app.mr1.taaa.ACTION_SHOW_ADHAN_OVERLAY"
        const val ACTION_STOP = "app.mr1.taaa.ACTION_STOP_ADHAN_OVERLAY"
        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_PLAY_SOUND = "play_sound"
        private const val CHANNEL_ID = "taaa_overlay_service_v1"
        private const val NOTIF_ID = 7744
    }

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var mediaPlayer: MediaPlayer? = null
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
        val playSound = intent?.getBooleanExtra(EXTRA_PLAY_SOUND, true) ?: true

        startForeground(NOTIF_ID, buildForegroundNotification(prayerName))
        showOverlayIfAllowed(prayerName)
        if (playSound) {
            playAzanSound()
        }

        // Safety auto-dismiss after 4 minutes max
        mainHandler.removeCallbacks(autoDismissRunnable)
        mainHandler.postDelayed(autoDismissRunnable, 4 * 60 * 1000L)

        return START_NOT_STICKY
    }

    private fun buildForegroundNotification(prayerName: String): Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_ID,
                        "نافذة الأذان",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "عرض نافذة الأذان كاملة فوق التطبيقات عند حلول الوقت"
                    }
                )
            }
        }

        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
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
            .setContentText("حَيَّ عَلَى الصَّلَاةِ — اضغط لإيقاف الأذان")
            .setContentIntent(openPending)
            .addAction(0, "إيقاف الأذان", stopPending)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setOngoing(true)
            .build()
    }

    private fun dp(value: Int): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        value.toFloat(),
        resources.displayMetrics
    ).toInt()

    private fun isNightPrayer(name: String): Boolean {
        return name.contains("الفجر") || name.contains("المغرب") || name.contains("العشاء")
    }

    /** Exact verified glyph map for Elgharib-5 Prayers.ttf */
    private fun prayerGlyph(name: String): String? = when {
        name.contains("الفجر") -> "1"
        name.contains("الظهر") -> "2"
        name.contains("العصر") -> "3"
        name.contains("المغرب") -> "4"
        name.contains("العشاء") -> "5"
        else -> null
    }

    private fun loadPrayerTypeface(): Typeface? {
        return try {
            Typeface.createFromAsset(assets, "fonts/elgharib_5_prayers.ttf")
        } catch (_: Exception) {
            null
        }
    }

    private fun loadUthmanicTypeface(): Typeface? {
        return try {
            Typeface.createFromAsset(assets, "fonts/uthmanic_hafs.otf")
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

    private fun showOverlayIfAllowed(prayerName: String) {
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

        val night = isNightPrayer(prayerName)
        val glyph = prayerGlyph(prayerName)
        val calligraphyTf = loadPrayerTypeface()
        val uthmanicTf = loadUthmanicTypeface()
        val timeText = SimpleDateFormat("hh:mm a", Locale("ar")).format(Date())

        val root = FrameLayout(this).apply {
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setBackgroundColor(Color.parseColor("#031410"))
        }

        // 1. Day/Night photo backdrop with subtle breathing scale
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
            PropertyValuesHolder.ofFloat(View.SCALE_X, 1.0f, 1.08f),
            PropertyValuesHolder.ofFloat(View.SCALE_Y, 1.0f, 1.08f)
        ).apply {
            duration = 11000L
            repeatCount = ValueAnimator.INFINITE
            repeatMode = ValueAnimator.REVERSE
            interpolator = AccelerateDecelerateInterpolator()
            start()
            animators.add(this)
        }

        // 2. Emerald atmospheric scrim
        val scrim = View(this).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                if (night) {
                    intArrayOf(
                        Color.parseColor("#BB030C18"),
                        Color.parseColor("#66041B19"),
                        Color.parseColor("#EE031410")
                    )
                } else {
                    intArrayOf(
                        Color.parseColor("#9906211A"),
                        Color.parseColor("#44041F18"),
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

        // 3. Foreground content column
        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(54), dp(24), dp(42))
        }

        // Top pill badge
        val topBadge = TextView(this).apply {
            text = "طاعة • نداء الصلاة"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(18), dp(8), dp(18), dp(8))
            background = GradientDrawable().apply {
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#55000000"))
                setStroke(dp(1), Color.parseColor("#88EFC87B"))
            }
        }
        content.addView(topBadge)

        // Flexible spacer top
        content.addView(View(this), LinearLayout.LayoutParams(0, 0, 1f))

        // Breathing golden aura ring + core emblem
        val auraWrap = FrameLayout(this)
        val ring1 = View(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.TRANSPARENT)
                setStroke(dp(2), Color.parseColor("#99EFC87B"))
            }
        }
        val ring2 = View(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#24EFC87B"))
                setStroke(dp(1), Color.parseColor("#66EFC87B"))
            }
        }
        val core = TextView(this).apply {
            text = "🕌"
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 28f)
            gravity = Gravity.CENTER
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(Color.parseColor("#0E6A55"), Color.parseColor("#043027"))
            ).apply {
                shape = GradientDrawable.OVAL
                setStroke(dp(2), Color.parseColor("#EFC87B"))
            }
        }
        auraWrap.addView(ring1, FrameLayout.LayoutParams(dp(116), dp(116), Gravity.CENTER))
        auraWrap.addView(ring2, FrameLayout.LayoutParams(dp(92), dp(92), Gravity.CENTER))
        auraWrap.addView(core, FrameLayout.LayoutParams(dp(70), dp(70), Gravity.CENTER))
        content.addView(auraWrap, LinearLayout.LayoutParams(dp(130), dp(130)))

        listOf(ring1 to 0L, ring2 to 500L).forEach { (view, delay) ->
            ObjectAnimator.ofPropertyValuesHolder(
                view,
                PropertyValuesHolder.ofFloat(View.SCALE_X, 0.85f, 1.24f),
                PropertyValuesHolder.ofFloat(View.SCALE_Y, 0.85f, 1.24f),
                PropertyValuesHolder.ofFloat(View.ALPHA, 0.9f, 0.12f)
            ).apply {
                duration = 1900L
                startDelay = delay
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
            setPadding(0, dp(16), 0, dp(8))
        }
        content.addView(hayya)

        // Prayer name in Elgharib-5 Prayers calligraphy font
        val title = TextView(this).apply {
            if (glyph != null && calligraphyTf != null) {
                text = glyph
                typeface = calligraphyTf
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 64f)
            } else {
                text = "صلاة $prayerName"
                typeface = Typeface.DEFAULT_BOLD
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 38f)
            }
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            setShadowLayer(18f, 0f, 4f, Color.parseColor("#AA000000"))
        }
        content.addView(title)

        // Time badge
        val timePill = TextView(this).apply {
            text = timeText
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 23f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(26), dp(9), dp(26), dp(9))
            background = GradientDrawable().apply {
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#2AFFFFFF"))
                setStroke(dp(1), Color.parseColor("#99EFC87B"))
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

        // Animated sound-wave equalizer bars
        val waveRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(0, dp(14), 0, dp(16))
        }
        for (i in 0..4) {
            val bar = View(this).apply {
                background = GradientDrawable().apply {
                    cornerRadius = dp(4).toFloat()
                    setColor(Color.parseColor("#EFC87B"))
                }
            }
            waveRow.addView(
                bar,
                LinearLayout.LayoutParams(dp(4), dp(18)).apply {
                    marginStart = dp(3)
                    marginEnd = dp(3)
                }
            )
            ObjectAnimator.ofFloat(bar, View.SCALE_Y, 0.35f, 1.0f).apply {
                duration = (420 + i * 90).toLong()
                startDelay = (i * 80).toLong()
                repeatCount = ValueAnimator.INFINITE
                repeatMode = ValueAnimator.REVERSE
                start()
                animators.add(this)
            }
        }
        content.addView(waveRow)

        // Adhan Duaa glass card (UthmanicHafs calligraphy)
        val duaa = TextView(this).apply {
            text = "اللَّهُمَّ رَبَّ هَٰذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            typeface = uthmanicTf ?: Typeface.DEFAULT
            setLineSpacing(0f, 1.5f)
            gravity = Gravity.CENTER
            setPadding(dp(18), dp(14), dp(18), dp(14))
            background = GradientDrawable().apply {
                cornerRadius = dp(20).toFloat()
                setColor(Color.parseColor("#55000000"))
                setStroke(dp(1), Color.parseColor("#2AFFFFFF"))
            }
        }
        content.addView(
            duaa,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        // Flexible spacer bottom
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

        // Secondary buttons row: كتم الصوت | فتح التطبيق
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
                setColor(Color.parseColor("#24FFFFFF"))
                setStroke(dp(1), Color.parseColor("#55FFFFFF"))
            }
            setPadding(dp(16), dp(12), dp(16), dp(12))
            setOnClickListener { releasePlayer() }
        }
        val openBtn = Button(this).apply {
            text = "فتح التطبيق"
            setTextColor(Color.parseColor("#EFC87B"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            typeface = Typeface.DEFAULT_BOLD
            isAllCaps = false
            background = GradientDrawable().apply {
                cornerRadius = dp(999).toFloat()
                setColor(Color.parseColor("#55000000"))
                setStroke(dp(1), Color.parseColor("#88EFC87B"))
            }
            setPadding(dp(16), dp(12), dp(16), dp(12))
            setOnClickListener {
                val launch = Intent(this@AdhanOverlayService, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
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
            mp.start()
        } catch (_: Exception) {
            releasePlayer()
        }
    }

    private fun releasePlayer() {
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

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
import android.net.Uri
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
import java.io.File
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
 * - Bundled `Tajawal` font for clock, date, badge, labels, and buttons
 * - True full-screen edge-to-edge covering display cutout / notch
 * - Soft-charcoal obsidian & warm champagne-gold identity
 */
class AdhanOverlayService : Service() {
    class AdhanViewHandle(
        val root: FrameLayout,
        private val animators: List<ValueAnimator>,
        private val voiceLabel: TextView,
        private val duaaCard: TextView,
        private val context: Context
    ) {
        fun showDuaaPlaying() {
            voiceLabel.text = "  دعاء ما بعد الأذان: الشيخ محمد متولي الشعراوي"
            voiceLabel.setTextColor(Color.parseColor("#FFE299"))
            duaaCard.background = GradientDrawable().apply {
                cornerRadius = dp(context, 22).toFloat()
                setColor(Color.parseColor("#7318191D"))
                setStroke(dp(context, 2), Color.parseColor("#CCE8C57A"))
            }
        }

        fun showAdhanPlaying() {
            voiceLabel.text = "  بصوت: ناصر القطامي (الأذان المدمج)"
            voiceLabel.setTextColor(Color.parseColor("#CCFFFFFF"))
            duaaCard.background = GradientDrawable().apply {
                cornerRadius = dp(context, 22).toFloat()
                setColor(Color.parseColor("#5418191D"))
                setStroke(dp(context, 1), Color.parseColor("#30FFFFFF"))
            }
        }

        fun cancel() {
            animators.forEach {
                try {
                    it.cancel()
                } catch (_: Exception) {}
            }
        }
    }

    companion object {
        const val ACTION_SHOW = "app.mr1.taaa.ACTION_SHOW_ADHAN_OVERLAY"
        const val ACTION_STOP = "app.mr1.taaa.ACTION_STOP_ADHAN_OVERLAY"
        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_PRAYER_INDEX = "prayer_index"
        const val EXTRA_PLAY_SOUND = "play_sound"
        const val EXTRA_PLAY_DUAA = "play_duaa"
        const val EXTRA_VOICE_NAME = "voice_name"
        const val EXTRA_VOICE_PATH = "voice_path"
        private const val CHANNEL_ID = "taaa_overlay_silent_fg_v2"
        private const val NOTIF_ID = 7744

        private fun dp(context: Context, value: Int): Int = TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            context.resources.displayMetrics
        ).toInt()

        private fun isNightPrayer(name: String, index: Int): Boolean {
            if (index == 0 || index == 4 || index == 5) return true
            return name.contains("الفجر") || name.contains("المغرب") || name.contains("العشاء")
        }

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

        private fun loadTypeface(context: Context, path: String): Typeface? {
            return try {
                Typeface.createFromAsset(context.assets, path)
            } catch (_: Exception) {
                null
            }
        }

        /** Shared living full-screen Adhan UI builder used by both overlay & lockscreen Activity. */
        fun buildAdhanView(
            context: Context,
            prayerName: String,
            prayerIndex: Int,
            @Suppress("UNUSED_PARAMETER") voiceName: String,
            onClose: () -> Unit,
            onToggleMute: (Button) -> Unit,
            onOpenPrayer: () -> Unit
        ): AdhanViewHandle {
            val animators = mutableListOf<ValueAnimator>()
            val night = isNightPrayer(prayerName, prayerIndex)
            val glyph = prayerGlyph(prayerName, prayerIndex)

            val calligraphyTf = loadTypeface(context, "fonts/elgharib_5_prayers.ttf")
            val uthmanicTf = loadTypeface(context, "fonts/uthmanic_hafs.otf")
            val tajawalBold = loadTypeface(context, "fonts/tajawal_bold.ttf") ?: Typeface.DEFAULT_BOLD
            val tajawalExtraBold = loadTypeface(context, "fonts/tajawal_extrabold.ttf") ?: tajawalBold
            val tajawalRegular = loadTypeface(context, "fonts/tajawal_regular.ttf") ?: Typeface.DEFAULT

            val timeText = SimpleDateFormat("hh:mm a", Locale("ar")).format(Date())
            val dateText = SimpleDateFormat("EEEE، d MMMM", Locale("ar")).format(Date())

            val root = FrameLayout(context).apply {
                layoutDirection = View.LAYOUT_DIRECTION_RTL
                setBackgroundColor(Color.parseColor("#141518"))
            }

            // 1. Living Ken Burns day/night backdrop
            val bgImage = ImageView(context).apply {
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

            // 2. Soft-charcoal obsidian gradient scrim (matches new app identity!)
            val scrim = View(context).apply {
                background = GradientDrawable(
                    GradientDrawable.Orientation.TOP_BOTTOM,
                    if (night) {
                        intArrayOf(
                            Color.parseColor("#C2141518"),
                            Color.parseColor("#661E2025"),
                            Color.parseColor("#A618191D"),
                            Color.parseColor("#F0121316")
                        )
                    } else {
                        intArrayOf(
                            Color.parseColor("#99212328"),
                            Color.parseColor("#441C1E22"),
                            Color.parseColor("#9E1B1C20"),
                            Color.parseColor("#EE141518")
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

            // 3. Twinkling starlight / warm golden dust motes
            val motesView = LightMotesView(context, night, seed = prayerIndex * 97 + 41)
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
            val content = LinearLayout(context).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER_HORIZONTAL
                setPadding(dp(context, 22), dp(context, 54), dp(context, 22), dp(context, 38))
            }

            // Top bar: pill badge + close button
            val topRow = LinearLayout(context).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
            }
            val topBadge = TextView(context).apply {
                text = (if (night) "☽  " else "☀  ") + "طاعة • نداء الصلاة"
                setTextColor(Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
                typeface = tajawalBold
                setPadding(dp(context, 15), dp(context, 7), dp(context, 15), dp(context, 7))
                background = GradientDrawable().apply {
                    cornerRadius = dp(context, 999).toFloat()
                    setColor(Color.parseColor("#541A1B1E"))
                    setStroke(dp(context, 1), Color.parseColor("#80E8C57A"))
                }
            }
            val closeBtn = TextView(context).apply {
                text = "✕"
                setTextColor(Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
                typeface = tajawalBold
                gravity = Gravity.CENTER
                background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(Color.parseColor("#661A1B1E"))
                    setStroke(dp(context, 1), Color.parseColor("#33FFFFFF"))
                }
                setOnClickListener { onClose() }
            }
            topRow.addView(topBadge)
            topRow.addView(View(context), LinearLayout.LayoutParams(0, 0, 1f))
            topRow.addView(closeBtn, LinearLayout.LayoutParams(dp(context, 42), dp(context, 42)))
            content.addView(
                topRow,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            content.addView(View(context), LinearLayout.LayoutParams(0, 0, 1f))

            // 3 breathing champagne-gold aura rings + vector mosque dome emblem
            val auraWrap = FrameLayout(context)
            val rings = List(3) {
                View(context).apply {
                    background = GradientDrawable().apply {
                        shape = GradientDrawable.OVAL
                        setColor(Color.TRANSPARENT)
                        setStroke(dp(context, 2), Color.parseColor("#99E8C57A"))
                    }
                }
            }
            rings.forEach {
                auraWrap.addView(
                    it,
                    FrameLayout.LayoutParams(dp(context, 76), dp(context, 76), Gravity.CENTER)
                )
            }
            val core = FrameLayout(context).apply {
                background = GradientDrawable(
                    GradientDrawable.Orientation.TR_BL,
                    intArrayOf(Color.parseColor("#32353C"), Color.parseColor("#18191D"))
                ).apply {
                    shape = GradientDrawable.OVAL
                    setStroke(dp(context, 2), Color.parseColor("#E8C57A"))
                }
                addView(
                    MosqueEmblemView(context),
                    FrameLayout.LayoutParams(dp(context, 38), dp(context, 38), Gravity.CENTER)
                )
            }
            auraWrap.addView(
                core,
                FrameLayout.LayoutParams(dp(context, 76), dp(context, 76), Gravity.CENTER)
            )
            content.addView(auraWrap, LinearLayout.LayoutParams(dp(context, 140), dp(context, 140)))

            rings.forEachIndexed { idx, view ->
                ObjectAnimator.ofPropertyValuesHolder(
                    view,
                    PropertyValuesHolder.ofFloat(View.SCALE_X, 0.92f, 1.88f),
                    PropertyValuesHolder.ofFloat(View.SCALE_Y, 0.92f, 1.88f),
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
            val hayya = TextView(context).apply {
                text = "حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ"
                setTextColor(Color.parseColor("#E8C57A"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 19.5f)
                typeface = uthmanicTf ?: tajawalBold
                gravity = Gravity.CENTER
                setPadding(0, dp(context, 14), 0, dp(context, 8))
            }
            content.addView(hayya)

            // Prayer name in royal Elgharib-5 Prayers calligraphy font
            val title = TextView(context).apply {
                if (glyph != null && calligraphyTf != null) {
                    text = glyph
                    typeface = calligraphyTf
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 68f)
                } else {
                    text = "صلاة $prayerName"
                    typeface = tajawalExtraBold
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 38f)
                }
                setTextColor(Color.WHITE)
                gravity = Gravity.CENTER
                setShadowLayer(24f, 0f, 4f, Color.parseColor("#99E8C57A"))
            }
            content.addView(title)

            // Time pill (Tajawal ExtraBold matching preview!)
            val timePill = TextView(context).apply {
                text = timeText
                setTextColor(Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
                typeface = tajawalExtraBold
                gravity = Gravity.CENTER
                setPadding(dp(context, 28), dp(context, 9), dp(context, 28), dp(context, 9))
                background = GradientDrawable().apply {
                    cornerRadius = dp(context, 999).toFloat()
                    setColor(Color.parseColor("#2AFFFFFF"))
                    setStroke(dp(context, 1), Color.parseColor("#99E8C57A"))
                }
            }
            content.addView(
                timePill,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply {
                    topMargin = dp(context, 12)
                }
            )

            // Date label (Tajawal Bold)
            val dateView = TextView(context).apply {
                text = dateText
                setTextColor(Color.parseColor("#D6FFFFFF"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                typeface = tajawalBold
                gravity = Gravity.CENTER
                setPadding(0, dp(context, 8), 0, 0)
            }
            content.addView(dateView)

            // Sound-wave equalizer bars + honest bundled audio label (Tajawal Bold)
            val metaRow = LinearLayout(context).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER
                setPadding(0, dp(context, 10), 0, dp(context, 16))
            }
            for (i in 0..4) {
                val bar = View(context).apply {
                    background = GradientDrawable().apply {
                        cornerRadius = dp(context, 4).toFloat()
                        setColor(Color.parseColor("#E8C57A"))
                    }
                }
                metaRow.addView(
                    bar,
                    LinearLayout.LayoutParams(dp(context, 3), dp(context, 17)).apply {
                        marginStart = dp(context, 2)
                        marginEnd = dp(context, 2)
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
            val voiceLabelView = TextView(context).apply {
                text = "  بصوت: ناصر القطامي (الأذان المدمج)"
                setTextColor(Color.parseColor("#CCFFFFFF"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
                typeface = tajawalBold
            }
            metaRow.addView(voiceLabelView)
            content.addView(metaRow)

            // Glassmorphic Adhan Duaa card (UthmanicHafs calligraphy)
            val duaa = TextView(context).apply {
                text = "اللَّهُمَّ رَبَّ هَٰذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ"
                setTextColor(Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 17.5f)
                typeface = uthmanicTf ?: tajawalRegular
                setLineSpacing(0f, 1.55f)
                gravity = Gravity.CENTER
                setPadding(dp(context, 18), dp(context, 14), dp(context, 18), dp(context, 14))
                background = GradientDrawable().apply {
                    cornerRadius = dp(context, 22).toFloat()
                    setColor(Color.parseColor("#5418191D"))
                    setStroke(dp(context, 1), Color.parseColor("#30FFFFFF"))
                }
            }
            content.addView(
                duaa,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            content.addView(View(context), LinearLayout.LayoutParams(0, 0, 1f))

            // Primary champagne-gold button: إيقاف الأذان وإغلاق (Tajawal ExtraBold)
            val stopBtn = Button(context).apply {
                text = "إيقاف الأذان وإغلاق"
                setTextColor(Color.parseColor("#18191D"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
                typeface = tajawalExtraBold
                isAllCaps = false
                background = GradientDrawable(
                    GradientDrawable.Orientation.LEFT_RIGHT,
                    intArrayOf(Color.parseColor("#F4D692"), Color.parseColor("#D4AA55"))
                ).apply {
                    cornerRadius = dp(context, 999).toFloat()
                }
                setPadding(dp(context, 24), dp(context, 15), dp(context, 24), dp(context, 15))
                setOnClickListener { onClose() }
            }
            content.addView(
                stopBtn,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            // Secondary buttons row: كتم الصوت / إعادة الأذان | الذهاب للصلاة
            val subRow = LinearLayout(context).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER
            }
            val muteBtn = Button(context).apply {
                text = "كتم الصوت"
                setTextColor(Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
                typeface = tajawalBold
                isAllCaps = false
                background = GradientDrawable().apply {
                    cornerRadius = dp(context, 999).toFloat()
                    setColor(Color.parseColor("#24FFFFFF"))
                    setStroke(dp(context, 1), Color.parseColor("#4DFFFFFF"))
                }
                setPadding(dp(context, 16), dp(context, 13), dp(context, 16), dp(context, 13))
            }
            muteBtn.setOnClickListener { onToggleMute(muteBtn) }

            val openBtn = Button(context).apply {
                text = "الذهاب للصلاة"
                setTextColor(Color.parseColor("#E8C57A"))
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
                typeface = tajawalBold
                isAllCaps = false
                background = GradientDrawable().apply {
                    cornerRadius = dp(context, 999).toFloat()
                    setColor(Color.parseColor("#541A1B1E"))
                    setStroke(dp(context, 1), Color.parseColor("#80E8C57A"))
                }
                setPadding(dp(context, 16), dp(context, 13), dp(context, 16), dp(context, 13))
                setOnClickListener { onOpenPrayer() }
            }
            subRow.addView(
                muteBtn,
                LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                    marginEnd = dp(context, 6)
                }
            )
            subRow.addView(
                openBtn,
                LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                    marginStart = dp(context, 6)
                }
            )
            content.addView(
                subRow,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply {
                    topMargin = dp(context, 12)
                }
            )

            root.addView(
                content,
                FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.MATCH_PARENT,
                    FrameLayout.LayoutParams.MATCH_PARENT
                )
            )

            if (voiceName.isNotBlank()) {
                voiceLabelView.text = "الأذان بصوت $voiceName"
            }
            return AdhanViewHandle(root, animators, voiceLabelView, duaa, context)
        }
    }

    private var windowManager: WindowManager? = null
    private var viewHandle: AdhanViewHandle? = null
    private var mediaPlayer: MediaPlayer? = null
    private var isAudioPlaying = false
    private var playDuaaAfterAdhan = true
    private var currentVoicePath: String? = null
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
        playDuaaAfterAdhan = intent?.getBooleanExtra(EXTRA_PLAY_DUAA, true) ?: true
        val voiceName = intent?.getStringExtra(EXTRA_VOICE_NAME) ?: ""
        currentVoicePath = intent?.getStringExtra(EXTRA_VOICE_PATH)

        // Cancel any competing prayer notification banners immediately
        AdhanOverlayReceiver.cancelCompetingPrayerNotifications(this)

        startForeground(NOTIF_ID, buildSilentForegroundNotification(prayerName, prayerIndex))
        showOverlayIfAllowed(prayerName, prayerIndex, voiceName)
        if (playSound) {
            playAzanSound()
        }

        // Safety auto-dismiss after 6 minutes max (covers full Adhan + Shaarawi Duaa)
        mainHandler.removeCallbacks(autoDismissRunnable)
        mainHandler.postDelayed(autoDismissRunnable, 6 * 60 * 1000L)

        return START_NOT_STICKY
    }

    private fun buildSilentForegroundNotification(
        prayerName: String,
        prayerIndex: Int
    ): Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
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
            .setColor(Color.parseColor("#24262B"))
            .setContentIntent(openPending)
            .addAction(0, "إيقاف الأذان", stopPending)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .setOngoing(true)
            .build()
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
                WindowManager.LayoutParams.FLAG_FULLSCREEN or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.CENTER
            // Cover camera cutout / notch seamlessly edge-to-edge on Android 9+
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }

        val handle = buildAdhanView(
            context = this,
            prayerName = prayerName,
            prayerIndex = prayerIndex,
            voiceName = voiceName,
            onClose = { stopAndCleanUp() },
            onToggleMute = { muteBtn ->
                if (isAudioPlaying) {
                    releasePlayer()
                    muteBtn.text = "إعادة الأذان"
                } else {
                    playAzanSound()
                    muteBtn.text = "كتم الصوت"
                }
            },
            onOpenPrayer = {
                val launch = Intent(this@AdhanOverlayService, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    putExtra("open_adhan", true)
                    putExtra("prayer_name", prayerName)
                    putExtra("prayer_index", prayerIndex)
                }
                startActivity(launch)
                stopAndCleanUp()
            }
        )

        @Suppress("DEPRECATION")
        handle.root.systemUiVisibility = (
            View.SYSTEM_UI_FLAG_FULLSCREEN or
                View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            )

        try {
            wm.addView(handle.root, params)
            viewHandle = handle
        } catch (_: Exception) {
            handle.cancel()
            viewHandle = null
        }
    }

    private fun playAzanSound() {
        releasePlayer()
        mainHandler.post { viewHandle?.showAdhanPlaying() }
        try {
            val selectedFile = currentVoicePath?.let { path ->
                File(path).takeIf { it.isFile && it.length() > 1024L }
            }
            val mp = (selectedFile?.let { MediaPlayer.create(this, Uri.fromFile(it)) }
                ?: MediaPlayer.create(this, R.raw.azan)) ?: return
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            mp.setOnCompletionListener {
                if (playDuaaAfterAdhan) {
                    playShaarawiDuaa()
                } else {
                    stopAndCleanUp()
                }
            }
            mp.setOnErrorListener { _, _, _ ->
                if (playDuaaAfterAdhan) {
                    playShaarawiDuaa()
                } else {
                    stopAndCleanUp()
                }
                true
            }
            mediaPlayer = mp
            isAudioPlaying = true
            mp.start()
        } catch (_: Exception) {
            releasePlayer()
        }
    }

    private fun playShaarawiDuaa() {
        releasePlayer()
        mainHandler.post { viewHandle?.showDuaaPlaying() }
        try {
            val mp = MediaPlayer.create(this, R.raw.dua_sharawi) ?: run {
                stopAndCleanUp()
                return
            }
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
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
            stopAndCleanUp()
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
        val h = viewHandle ?: return
        h.cancel()
        try {
            windowManager?.removeView(h.root)
        } catch (_: Exception) {}
        viewHandle = null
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
        color = Color.parseColor("#E8C57A")
        style = Paint.Style.FILL
    }

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        canvas.drawRoundRect(RectF(w * 0.22f, h * 0.56f, w * 0.78f, h * 0.88f), 4f, 4f, paint)
        val dome = Path().apply {
            moveTo(w * 0.28f, h * 0.56f)
            cubicTo(w * 0.28f, h * 0.26f, w * 0.50f, h * 0.20f, w * 0.50f, h * 0.14f)
            cubicTo(w * 0.50f, h * 0.20f, w * 0.72f, h * 0.26f, w * 0.72f, h * 0.56f)
            close()
        }
        canvas.drawPath(dome, paint)
        canvas.drawRoundRect(RectF(w * 0.10f, h * 0.34f, w * 0.18f, h * 0.88f), 3f, 3f, paint)
        canvas.drawRoundRect(RectF(w * 0.82f, h * 0.34f, w * 0.90f, h * 0.88f), 3f, 3f, paint)
        val cut = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#18191D") }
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

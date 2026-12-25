package app.mr1.taaa

import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import java.io.File

/**
 * Full-screen lockscreen Adhan Activity launched via [setFullScreenIntent] on
 * Android 10–15 when the device is locked or the screen is off.
 * Shares the exact same living UI, Tajawal + Elgharib5 + UthmanicHafs fonts,
 * and soft-charcoal / champagne-gold identity as [AdhanOverlayService].
 */
class AdhanActivity : Activity() {
    companion object {
        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_PRAYER_INDEX = "prayer_index"
        const val EXTRA_PLAY_SOUND = "play_sound"
        const val EXTRA_PLAY_DUAA = "play_duaa"
        const val EXTRA_VOICE_NAME = "voice_name"
        const val EXTRA_VOICE_PATH = "voice_path"
        const val LOCKSCREEN_NOTIF_ID = 7745
    }

    private var mediaPlayer: MediaPlayer? = null
    private var viewHandle: AdhanOverlayService.AdhanViewHandle? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val autoDismissRunnable = Runnable { finishAndCleanup() }
    private var isAudioPlaying = false
    private var playDuaaAfterAdhan = true
    private var currentVoicePath: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Wake screen & show cleanly above secure lockscreen (Android 8.1+ APIs + legacy flags)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        @Suppress("DEPRECATION")
        window.addFlags(
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
        )

        // Cover full display including camera notch / punch-hole cutout
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
        }

        hideSystemBars()
        renderFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        if (intent != null) {
            setIntent(intent)
            renderFromIntent(intent)
        }
    }

    private fun hideSystemBars() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.insetsController?.let { controller ->
                controller.hide(WindowInsets.Type.statusBars() or WindowInsets.Type.navigationBars())
                controller.systemBarsBehavior =
                    WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = (
                View.SYSTEM_UI_FLAG_FULLSCREEN or
                    View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
                    View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                    View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
                    View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                )
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideSystemBars()
    }

    private fun renderFromIntent(intent: Intent) {
        val prayerName = intent.getStringExtra(EXTRA_PRAYER_NAME) ?: "الصلاة"
        val prayerIndex = intent.getIntExtra(EXTRA_PRAYER_INDEX, -1)
        val playSound = intent.getBooleanExtra(EXTRA_PLAY_SOUND, true)
        playDuaaAfterAdhan = intent.getBooleanExtra(EXTRA_PLAY_DUAA, true)
        val voiceName = intent.getStringExtra(EXTRA_VOICE_NAME) ?: ""
        currentVoicePath = intent.getStringExtra(EXTRA_VOICE_PATH)

        // Cancel competing prayer notification banners (keep no duplicate sounds)
        AdhanOverlayReceiver.cancelCompetingPrayerNotifications(this)

        viewHandle?.cancel()
        val handle = AdhanOverlayService.buildAdhanView(
            context = this,
            prayerName = prayerName,
            prayerIndex = prayerIndex,
            voiceName = voiceName,
            onClose = { finishAndCleanup() },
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
                val launch = Intent(this, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    putExtra("open_adhan", true)
                    putExtra("prayer_name", prayerName)
                    putExtra("prayer_index", prayerIndex)
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
                    if (km.isKeyguardLocked) {
                        km.requestDismissKeyguard(this, null)
                    }
                }
                startActivity(launch)
                finishAndCleanup()
            }
        )
        viewHandle = handle
        setContentView(handle.root)

        if (playSound) {
            playAzanSound()
        }

        mainHandler.removeCallbacks(autoDismissRunnable)
        mainHandler.postDelayed(autoDismissRunnable, 6 * 60 * 1000L)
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
                    finishAndCleanup()
                }
            }
            mp.setOnErrorListener { _, _, _ ->
                if (playDuaaAfterAdhan) {
                    playShaarawiDuaa()
                } else {
                    finishAndCleanup()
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
                finishAndCleanup()
                return
            }
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            mp.setOnCompletionListener { finishAndCleanup() }
            mp.setOnErrorListener { _, _, _ ->
                finishAndCleanup()
                true
            }
            mediaPlayer = mp
            isAudioPlaying = true
            mp.start()
        } catch (_: Exception) {
            finishAndCleanup()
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

    private fun finishAndCleanup() {
        mainHandler.removeCallbacks(autoDismissRunnable)
        releasePlayer()
        viewHandle?.cancel()
        viewHandle = null
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(LOCKSCREEN_NOTIF_ID)
        finish()
    }

    override fun onDestroy() {
        mainHandler.removeCallbacks(autoDismissRunnable)
        releasePlayer()
        viewHandle?.cancel()
        viewHandle = null
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(LOCKSCREEN_NOTIF_ID)
        super.onDestroy()
    }
}

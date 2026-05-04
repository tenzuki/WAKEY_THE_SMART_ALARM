package com.example.wakey

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.content.Context.MODE_PRIVATE
import androidx.core.app.NotificationCompat

class AlarmForegroundService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private val handler = Handler(Looper.getMainLooper())
    private var currentVolume = 0
    private var minAllowedVolume = 0
    private var isStrictMode = true
    private var volumeReceiver: BroadcastReceiver? = null
    private var userPresentReceiver: BroadcastReceiver? = null
    private var latestAlarmIntent: Intent? = null
    private var mediaRampVolume = 0.2f
    private val mediaRampRunnable = object : Runnable {
        override fun run() {
            val player = mediaPlayer ?: return
            if (!player.isPlaying) return
            mediaRampVolume = (mediaRampVolume + 0.08f).coerceAtMost(1.0f)
            player.setVolume(mediaRampVolume, mediaRampVolume)
            if (mediaRampVolume < 1.0f) {
                handler.postDelayed(this, 2000)
            }
        }
    }

    private val volumeRampRunnable = object : Runnable {
        override fun run() {
            if (isStrictMode) return // No ramp, stay at max
            val audioManager = getSystemService(AudioManager::class.java)
            val max = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            if (currentVolume < max) {
                currentVolume = (currentVolume + 1).coerceAtMost(max)
                audioManager.setStreamVolume(AudioManager.STREAM_ALARM, currentVolume, 0)
            }
            handler.postDelayed(this, 8000)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        latestAlarmIntent = intent
        createNotificationChannel()
        startForeground(2001, createNotification(intent))
        startAlarmAudio(intent)
        monitorVolume()
        monitorUserUnlockAndNudgeUi()
        // Aggressive bring-to-front attempts to handle OEM/background restrictions.
        nudgeAlarmUi(intent)
        handler.post(volumeRampRunnable)
        // Mark alarm as active so RitualBroadcastReceiver can yield if needed.
        val isRitual = !intent?.getStringExtra(AlarmConstants.EXTRA_RITUAL_ID).isNullOrBlank()
        if (!isRitual) {
            getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                .edit().putBoolean("flutter.is_alarm_active", true).apply()
        }
        return START_STICKY
    }

    private fun startAlarmAudio(intent: Intent?) {
        isStrictMode = intent?.getBooleanExtra(AlarmConstants.EXTRA_IS_STRICT_MODE, true) ?: true
        stopAlarmAudio()
        val audioManager = getSystemService(AudioManager::class.java)
        val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
        if (isStrictMode) {
            currentVolume = maxVolume
            minAllowedVolume = maxVolume
        } else {
            currentVolume = (maxVolume / 3).coerceAtLeast(1)
            minAllowedVolume = (maxVolume / 2).coerceAtLeast(1)
        }
        audioManager.setStreamVolume(AudioManager.STREAM_ALARM, currentVolume, 0)

        val baseToneString = intent?.getStringExtra(AlarmConstants.EXTRA_TONE_URI) ?: ""
        val effectiveTone = applyPremiumToneAccessPolicy(baseToneString)
        val normalized = normalizeToneUri(effectiveTone)

        // Try the most reliable approach first: raw resource via FileDescriptor.
        // This avoids all URI resolution issues (namespace vs applicationId mismatch).
        val played = if (normalized.startsWith("raw/")) {
            tryPlayRawResource(normalized.substring(4))
        } else {
            false
        }

        if (!played) {
            // Last resort: system default alarm tone
            tryPlayFallbackAlarmTone()
        }
    }

    /**
     * Maps a raw resource name to its integer ID using a compile-time `when`
     * expression. Unlike Java reflection, this is 100% safe under R8/ProGuard
     * minification because R.raw.* constants are resolved at compile time.
     */
    private fun rawResId(resName: String): Int = when (resName) {
        "grandma_level_1"  -> R.raw.grandma_level_1
        "grandma_level_2"  -> R.raw.grandma_level_2
        "grandma_level_3"  -> R.raw.grandma_level_3
        "grandma_level_4"  -> R.raw.grandma_level_4
        "grandma_level_5"  -> R.raw.grandma_level_5
        "grandma_level_6"  -> R.raw.grandma_level_6
        "grandma_level_7"  -> R.raw.grandma_level_7
        "grandma_level_8"  -> R.raw.grandma_level_8
        "grandma_level_9"  -> R.raw.grandma_level_9
        "grandma_level_10" -> R.raw.grandma_level_10
        "grandma_mild"     -> R.raw.grandma_mild
        "grandma_strong"   -> R.raw.grandma_strong
        "grandma_maxx"     -> R.raw.grandma_maxx
        else               -> 0
    }

    /**
     * Opens a raw resource by name via FileDescriptor and plays it.
     * Uses rawResId() instead of reflection — safe in release/minified builds.
     */
    private fun tryPlayRawResource(resName: String): Boolean {
        return try {
            val resId = rawResId(resName)
            if (resId == 0) return false

            val afd = resources.openRawResourceFd(resId)
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.declaredLength)
                afd.close()
                isLooping = true
                prepare()
                setVolume(0.2f, 0.2f)
                start()
            }
            mediaRampVolume = 0.2f
            handler.postDelayed(mediaRampRunnable, 2000)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun tryPlayFallbackAlarmTone() {
        try {
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(
                    this@AlarmForegroundService,
                    android.provider.Settings.System.DEFAULT_ALARM_ALERT_URI
                )
                isLooping = true
                prepare()
                start()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    // resolveToneUri kept for previewAlarmAudio compatibility
    private fun resolveToneUri(rawTone: String?): Uri {
        val normalized = normalizeToneUri(rawTone)
        if (normalized.startsWith("raw/")) {
            val resId = rawResId(normalized.substring(4))
            if (resId != 0) {
                return Uri.parse("android.resource://$packageName/$resId")
            }
        }
        if (normalized.contains("://")) {
            return Uri.parse(normalized)
        }
        return android.provider.Settings.System.DEFAULT_ALARM_ALERT_URI
    }

    private fun normalizeToneUri(rawTone: String?): String {
        val cleaned = rawTone?.trim().orEmpty()
        if (cleaned.isBlank()) {
            return "raw/grandma_mild"
        }
        if (cleaned.startsWith("raw/") || cleaned.contains("://")) {
            return cleaned
        }
        return "raw/$cleaned"
    }

    private fun applyPremiumToneAccessPolicy(rawTone: String?): String {
        val normalized = normalizeToneUri(rawTone)
        val levelMatch = Regex("grandma_level_(\\d+)").find(normalized)
        val level = levelMatch?.groupValues?.getOrNull(1)?.toIntOrNull() ?: 1
        if (level <= 5) {
            return normalized
        }

        val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        val premiumEnabled = prefs.getBoolean("flutter.premium_enabled", false)
        if (premiumEnabled) {
            return normalized
        }

        val remaining = prefs.getInt("flutter.high_tone_uses_remaining", 0)
        if (remaining <= 0) {
            return "raw/grandma_level_5"
        }

        prefs.edit().putInt("flutter.high_tone_uses_remaining", remaining - 1).apply()
        return normalized
    }

    private fun monitorVolume() {
        volumeReceiver?.let { unregisterReceiver(it) }
        volumeReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val audioManager = getSystemService(AudioManager::class.java)
                val current = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)
                if (current < minAllowedVolume) {
                    audioManager.setStreamVolume(AudioManager.STREAM_ALARM, minAllowedVolume, 0)
                }
            }
        }
        val filter = IntentFilter("android.media.VOLUME_CHANGED_ACTION")
        registerReceiver(volumeReceiver, filter)
    }

    private fun monitorUserUnlockAndNudgeUi() {
        if (userPresentReceiver != null) {
            return
        }
        userPresentReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val action = intent?.action ?: return
                if (action == Intent.ACTION_USER_PRESENT || action == Intent.ACTION_SCREEN_ON) {
                    nudgeAlarmUi(latestAlarmIntent)
                }
            }
        }
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_SCREEN_ON)
        }
        registerReceiver(userPresentReceiver, filter)
    }

    private fun nudgeAlarmUi(intent: Intent?) {
        val launch = buildAlarmLaunchIntent(intent)
        fun tryLaunch() {
            try {
                startActivity(launch)
            } catch (_: Exception) {
                // Some devices block background starts. Full-screen notification
                // and future retries/user-unlock events will still try.
            }
        }
        tryLaunch()
        handler.postDelayed({ tryLaunch() }, 700)
        handler.postDelayed({ tryLaunch() }, 1800)
    }

    private fun stopAlarmAudio() {
        mediaPlayer?.stop()
        mediaPlayer?.release()
        mediaPlayer = null
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        val restartIntent = Intent(applicationContext, AlarmForegroundService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(restartIntent)
        } else {
            startService(restartIntent)
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        stopAlarmAudio()
        volumeReceiver?.let {
            unregisterReceiver(it)
            volumeReceiver = null
        }
        userPresentReceiver?.let {
            unregisterReceiver(it)
            userPresentReceiver = null
        }
        // Clear alarm-active flag so rituals can proceed after alarm is dismissed.
        getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            .edit().putBoolean("flutter.is_alarm_active", false).apply()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotification(intent: Intent?): Notification {
        val launchIntent = buildAlarmLaunchIntent(intent)
        val requestCode = (
            intent?.getStringExtra(AlarmConstants.EXTRA_ALARM_ID)
                ?: intent?.getStringExtra(AlarmConstants.EXTRA_RITUAL_ID)
                ?: "wakey_alarm"
            ).hashCode()
        val launchPendingIntent = PendingIntent.getActivity(
            this,
            requestCode,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val isRitual = !intent?.getStringExtra(AlarmConstants.EXTRA_RITUAL_ID).isNullOrBlank()
        val title = if (isRitual) "Wakey Ritual Active" else "Wakey Alarm Active"
        val text = if (isRitual) "Slide DONE to complete ritual" else "Complete your mission to stop alarm"

        return NotificationCompat.Builder(this, AlarmConstants.NOTIFICATION_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(BitmapFactory.decodeResource(resources, R.drawable.logo_notification))
            .setContentTitle(title)
            .setContentText(text)
            .setOngoing(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(launchPendingIntent)
            .setFullScreenIntent(launchPendingIntent, true)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .build()
    }

    private fun buildAlarmLaunchIntent(intent: Intent?): Intent {
        val alarmId = intent?.getStringExtra(AlarmConstants.EXTRA_ALARM_ID)
        val ritualId = intent?.getStringExtra(AlarmConstants.EXTRA_RITUAL_ID)
        val triggerAtMillis = intent?.getLongExtra(
            AlarmConstants.EXTRA_TRIGGER_AT_MILLIS,
            System.currentTimeMillis()
        ) ?: System.currentTimeMillis()

        return Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            )
            if (!alarmId.isNullOrBlank()) {
                putExtra(AlarmConstants.EXTRA_ALARM_ID, alarmId)
            }
            if (!ritualId.isNullOrBlank()) {
                putExtra(AlarmConstants.EXTRA_RITUAL_ID, ritualId)
            }
            putExtra(AlarmConstants.EXTRA_TRIGGER_AT_MILLIS, triggerAtMillis)
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val channel = NotificationChannel(
            AlarmConstants.NOTIFICATION_CHANNEL_ID,
            AlarmConstants.NOTIFICATION_CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH
        )
        channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        channel.description = "Critical alarm alerts from Wakey"
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(channel)
    }
}

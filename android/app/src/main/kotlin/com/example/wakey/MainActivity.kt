package com.example.wakey

import android.app.AlarmManager
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import android.media.MediaPlayer

class MainActivity : FlutterActivity(), MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private var initialAlarmTrigger: Map<String, Any>? = null
    private var initialRitualTrigger: Map<String, Any>? = null
    private var previewPlayer: MediaPlayer? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        )
        captureTriggerIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wakey/alarm")
        channel.setMethodCallHandler(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureTriggerIntent(intent)
    }

    private fun captureTriggerIntent(intent: Intent?) {
        val triggerAtMillis = intent?.getLongExtra(
            AlarmConstants.EXTRA_TRIGGER_AT_MILLIS,
            System.currentTimeMillis()
        ) ?: System.currentTimeMillis()
        val alarmId = intent?.getStringExtra(AlarmConstants.EXTRA_ALARM_ID)
        if (!alarmId.isNullOrBlank()) {
            val payload = mapOf(
                "alarmId" to alarmId,
                "triggerAtMillis" to triggerAtMillis
            )
            initialAlarmTrigger = payload
            if (::channel.isInitialized) {
                channel.invokeMethod("alarmTriggered", payload)
            }
        }
        val ritualId = intent?.getStringExtra(AlarmConstants.EXTRA_RITUAL_ID)
        if (!ritualId.isNullOrBlank()) {
            val payload = mapOf(
                "ritualId" to ritualId,
                "triggerAtMillis" to triggerAtMillis
            )
            initialRitualTrigger = payload
            if (::channel.isInitialized) {
                channel.invokeMethod("ritualTriggered", payload)
            }
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scheduleAlarm" -> {
                val args = call.arguments as Map<*, *>
                AlarmScheduler.scheduleAlarm(this, args)
                result.success(true)
            }
            "cancelAlarm" -> {
                val args = call.arguments as Map<*, *>
                val alarmId = args["alarmId"] as String
                AlarmScheduler.cancelAlarm(this, alarmId)
                result.success(true)
            }
            "getInitialAlarmTrigger" -> result.success(initialAlarmTrigger)
            "getInitialRitualTrigger" -> result.success(initialRitualTrigger)
            "clearInitialAlarmTrigger" -> {
                initialAlarmTrigger = null
                result.success(true)
            }
            "clearInitialRitualTrigger" -> {
                initialRitualTrigger = null
                result.success(true)
            }
            "stopAlarmService" -> {
                stopService(Intent(this, AlarmForegroundService::class.java))
                result.success(true)
            }
            "requestExactAlarmPermission" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val alarmManager = getSystemService(AlarmManager::class.java)
                    if (!alarmManager.canScheduleExactAlarms()) {
                        val permissionIntent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(permissionIntent)
                    }
                    result.success(alarmManager.canScheduleExactAlarms())
                } else {
                    result.success(true)
                }
            }
            "requestNotificationPermission" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    val granted = ContextCompat.checkSelfPermission(
                        this,
                        android.Manifest.permission.POST_NOTIFICATIONS
                    ) == PackageManager.PERMISSION_GRANTED
                    if (!granted) {
                        requestPermissions(
                            arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                            4101
                        )
                    }
                    result.success(granted)
                } else {
                    result.success(true)
                }
            }
            "openNotificationSettings" -> {
                val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                }
                startActivity(intent)
                result.success(true)
            }
            "openBatteryOptimizationSettings" -> {
                val opened = openBatteryOptimizationSettings()
                result.success(opened)
            }
            "openFullScreenIntentSettings" -> {
                val opened = openFullScreenIntentSettings()
                result.success(opened)
            }
            "getAlarmReliabilityStatus" -> {
                result.success(getAlarmReliabilityStatus())
            }
            "scheduleRitual" -> {
                val args = call.arguments as Map<*, *>
                val ritualId = args["ritualId"] as String
                val title = args["title"] as String
                val triggerAtMillis = (args["triggerAtMillis"] as Number).toLong()
                RitualScheduler.scheduleRitual(this, ritualId, title, triggerAtMillis)
                result.success(true)
            }
            "cancelRitual" -> {
                val args = call.arguments as Map<*, *>
                val ritualId = args["ritualId"] as String
                RitualScheduler.cancelRitual(this, ritualId)
                result.success(true)
            }
            "previewAlarmAudio" -> {
                val args = call.arguments as Map<*, *>
                val baseToneString = args["toneUri"] as String
                previewPlayer?.stop()
                previewPlayer?.release()
                previewPlayer = null

                val toneUri = resolveToneUri(baseToneString)

                try {
                    previewPlayer = MediaPlayer.create(this, toneUri)
                    previewPlayer?.start()
                } catch (e: Exception) {
                    e.printStackTrace()
                }
                result.success(true)
            }
            "stopPreviewAudio" -> {
                previewPlayer?.stop()
                previewPlayer?.release()
                previewPlayer = null
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun getAlarmReliabilityStatus(): Map<String, Any> {
        val exactAlarmEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSystemService(AlarmManager::class.java).canScheduleExactAlarms()
        } else {
            true
        }
        val batteryOptimizationIgnored = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val pm = getSystemService(PowerManager::class.java)
            pm.isIgnoringBatteryOptimizations(packageName)
        } else {
            true
        }
        val notificationsEnabled = NotificationManagerCompat.from(this).areNotificationsEnabled()
        val fullScreenIntentEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            getSystemService(NotificationManager::class.java).canUseFullScreenIntent()
        } else {
            true
        }
        return mapOf(
            "exactAlarmEnabled" to exactAlarmEnabled,
            "batteryOptimizationIgnored" to batteryOptimizationIgnored,
            "notificationsEnabled" to notificationsEnabled,
            "fullScreenIntentEnabled" to fullScreenIntentEnabled
        )
    }

    private fun openBatteryOptimizationSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }
        val pm = getSystemService(PowerManager::class.java)
        if (pm.isIgnoringBatteryOptimizations(packageName)) {
            return true
        }
        return try {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            try {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                true
            } catch (_: Exception) {
                startActivity(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.parse("package:$packageName")
                    }
                )
                true
            }
        }
    }

    private fun openFullScreenIntentSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            return true
        }
        val nm = getSystemService(NotificationManager::class.java)
        if (nm.canUseFullScreenIntent()) {
            return true
        }
        return try {
            val intent = Intent("android.settings.MANAGE_APP_USE_FULL_SCREEN_INTENT").apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
            startActivity(fallback)
            true
        }
    }

    private fun resolveToneUri(rawTone: String?): Uri {
        val normalized = normalizeToneUri(rawTone)
        if (normalized.startsWith("raw/")) {
            val resName = normalized.substring(4)
            val resId = resources.getIdentifier(resName, "raw", packageName)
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
}

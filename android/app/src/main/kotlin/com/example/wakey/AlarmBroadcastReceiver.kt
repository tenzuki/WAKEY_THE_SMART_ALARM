package com.example.wakey

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class AlarmBroadcastReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarmId = intent.getStringExtra(AlarmConstants.EXTRA_ALARM_ID) ?: return
        val triggerAt = intent.getLongExtra(
            AlarmConstants.EXTRA_TRIGGER_AT_MILLIS,
            System.currentTimeMillis()
        )

        // Set the alarm-active flag HERE (synchronously) before starting the service.
        // This ensures any concurrent RitualBroadcastReceiver.onReceive calls that
        // happen on the same main-thread queue will see the flag as true and queue
        // themselves as pending rather than interrupting the alarm.
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit().putBoolean("flutter.is_alarm_active", true).apply()

        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            putExtras(intent)
            putExtra(AlarmConstants.EXTRA_STARTED_AT, System.currentTimeMillis())
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(AlarmConstants.EXTRA_ALARM_ID, alarmId)
            putExtra(AlarmConstants.EXTRA_TRIGGER_AT_MILLIS, triggerAt)
        }
        try {
            context.startActivity(launchIntent)
        } catch (_: Exception) {
            // Android may block direct background activity launch on some versions.
            // Foreground service full-screen notification is the reliable fallback.
        }
    }
}

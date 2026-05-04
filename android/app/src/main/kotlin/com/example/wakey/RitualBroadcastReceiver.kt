package com.example.wakey

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray

class RitualBroadcastReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val ritualId = intent.getStringExtra("ritualId") ?: return
        val title = intent.getStringExtra("title") ?: "Ritual Time!"
        val triggerAt = intent.getLongExtra("triggerAtMillis", System.currentTimeMillis())

        // Guard 1: Alarm is already running (flag set by AlarmBroadcastReceiver).
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val isAlarmActive = flutterPrefs.getBoolean("flutter.is_alarm_active", false)

        // Guard 2: An alarm is SCHEDULED to fire around now (within ±10 minutes).
        // This is checked against the stored alarm schedule — immune to broadcast
        // ordering race conditions. If alarm and ritual are set for the same time,
        // this returns true when the ritual broadcast fires, regardless of which
        // broadcast Android delivers first.
        val isAlarmNear = isAlarmScheduledNow(context)

        if (isAlarmActive || isAlarmNear) {
            // Alarm takes priority. Stay silent — the alarm success screen will
            // detect this ritual via Riverpod (Hive) and show it after mission.
            val nextTriggerAt = triggerAt + 24L * 60L * 60L * 1000L
            RitualScheduler.scheduleRitual(context, ritualId, title, nextTriggerAt)
            return
        }

        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            putExtra(AlarmConstants.EXTRA_RITUAL_ID, ritualId)
            putExtra(AlarmConstants.EXTRA_TONE_URI, "raw/grandma_mild")
            putExtra(AlarmConstants.EXTRA_IS_STRICT_MODE, false)
            putExtra(AlarmConstants.EXTRA_TRIGGER_AT_MILLIS, triggerAt)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(AlarmConstants.EXTRA_RITUAL_ID, ritualId)
            putExtra(AlarmConstants.EXTRA_TRIGGER_AT_MILLIS, triggerAt)
        }
        try {
            context.startActivity(launchIntent)
        } catch (_: Exception) {
            // Foreground service notification full-screen intent handles fallback.
        }

        val nextTriggerAt = triggerAt + 24L * 60L * 60L * 1000L
        RitualScheduler.scheduleRitual(context, ritualId, title, nextTriggerAt)
    }

    /**
     * Returns true if any stored alarm has a triggerAtMillis within the last
     * 2 minutes or next 10 minutes. This lets us suppress the ritual even when
     * the ritual broadcast fires BEFORE the alarm broadcast — the typical race.
     */
    private fun isAlarmScheduledNow(context: Context): Boolean {
        return try {
            val prefs = context.getSharedPreferences(AlarmConstants.PREF_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(AlarmConstants.PREF_ALARMS, "[]") ?: "[]"
            val alarms = JSONArray(raw)
            val now = System.currentTimeMillis()
            val windowStart = now - 2L * 60L * 1000L   // alarm fired up to 2 min ago
            val windowEnd   = now + 10L * 60L * 1000L  // alarm fires within next 10 min
            for (i in 0 until alarms.length()) {
                val alarm = alarms.optJSONObject(i) ?: continue
                val t = alarm.optLong("triggerAtMillis", 0L)
                if (t in windowStart..windowEnd) return true
            }
            false
        } catch (_: Exception) {
            false
        }
    }
}

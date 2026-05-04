package com.example.wakey

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

object AlarmScheduler {
    fun scheduleAlarm(context: Context, args: Map<*, *>) {
        val alarmId = args["alarmId"] as String
        val triggerAtMillis = (args["triggerAtMillis"] as Number).toLong()
        val intent = buildAlarmIntent(context, args)
        val pendingIntent = buildPendingIntent(context, alarmId, intent)

        val alarmManager = context.getSystemService(AlarmManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pendingIntent
            )
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
        }
        upsertStoredAlarm(context, args)
        refreshWidget(context)
    }

    fun cancelAlarm(context: Context, alarmId: String) {
        val alarmIntent = Intent(context, AlarmBroadcastReceiver::class.java)
        val pendingIntent = buildPendingIntent(context, alarmId, alarmIntent)
        val alarmManager = context.getSystemService(AlarmManager::class.java)
        alarmManager.cancel(pendingIntent)
        removeStoredAlarm(context, alarmId)
        refreshWidget(context)
    }

    fun rescheduleAfterBoot(context: Context) {
        val stored = getStoredAlarms(context)
        for (i in 0 until stored.length()) {
            val obj = stored.optJSONObject(i) ?: continue
            val map = mutableMapOf<String, Any>(
                "alarmId" to obj.getString("alarmId"),
                "hour" to obj.optInt("hour", 7),
                "minute" to obj.optInt("minute", 0),
                "repeatDays" to mutableListOf<Int>(),
                "toneUri" to obj.optString("toneUri", ""),
                "missionType" to obj.optString("missionType", "math"),
                "difficulty" to obj.optInt("difficulty", 1),
                "isStrictMode" to obj.optBoolean("isStrictMode", true)
            )

            val repeatDaysJson = obj.optJSONArray("repeatDays") ?: JSONArray()
            val repeatDays = mutableListOf<Int>()
            for (j in 0 until repeatDaysJson.length()) {
                repeatDays.add(repeatDaysJson.optInt(j))
            }
            map["repeatDays"] = repeatDays

            val triggerAt = computeNextTrigger(
                obj.optLong("triggerAtMillis", System.currentTimeMillis()),
                obj.optInt("hour", 7),
                obj.optInt("minute", 0),
                repeatDays
            )
            map["triggerAtMillis"] = triggerAt
            scheduleAlarm(context, map)
        }
    }

    private fun buildAlarmIntent(context: Context, args: Map<*, *>): Intent {
        return Intent(context, AlarmBroadcastReceiver::class.java).apply {
            putExtra(AlarmConstants.EXTRA_ALARM_ID, args["alarmId"] as String)
            putExtra(AlarmConstants.EXTRA_HOUR, (args["hour"] as Number).toInt())
            putExtra(AlarmConstants.EXTRA_MINUTE, (args["minute"] as Number).toInt())
            putIntegerArrayListExtra(
                AlarmConstants.EXTRA_REPEAT_DAYS,
                ArrayList((args["repeatDays"] as List<*>).map { (it as Number).toInt() })
            )
            putExtra(AlarmConstants.EXTRA_TONE_URI, args["toneUri"] as String)
            putExtra(AlarmConstants.EXTRA_MISSION_TYPE, args["missionType"] as String)
            putExtra(AlarmConstants.EXTRA_DIFFICULTY, (args["difficulty"] as Number).toInt())
            putExtra(
                AlarmConstants.EXTRA_TRIGGER_AT_MILLIS,
                (args["triggerAtMillis"] as Number).toLong()
            )
            putExtra(AlarmConstants.EXTRA_IS_STRICT_MODE, args["isStrictMode"] as Boolean)
        }
    }

    private fun buildPendingIntent(
        context: Context,
        alarmId: String,
        intent: Intent
    ): PendingIntent {
        val requestCode = alarmId.hashCode()
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, requestCode, intent, flags)
    }

    private fun upsertStoredAlarm(context: Context, args: Map<*, *>) {
        val alarms = getStoredAlarms(context)
        val alarmId = args["alarmId"] as String
        var replaced = false
        val updated = JSONArray()
        for (i in 0 until alarms.length()) {
            val existing = alarms.optJSONObject(i) ?: continue
            if (existing.optString("alarmId") == alarmId) {
                updated.put(toJson(args))
                replaced = true
            } else {
                updated.put(existing)
            }
        }
        if (!replaced) {
            updated.put(toJson(args))
        }
        saveStoredAlarms(context, updated)
    }

    private fun removeStoredAlarm(context: Context, alarmId: String) {
        val alarms = getStoredAlarms(context)
        val updated = JSONArray()
        for (i in 0 until alarms.length()) {
            val existing = alarms.optJSONObject(i) ?: continue
            if (existing.optString("alarmId") != alarmId) {
                updated.put(existing)
            }
        }
        saveStoredAlarms(context, updated)
    }

    private fun toJson(args: Map<*, *>): JSONObject {
        return JSONObject().apply {
            put("alarmId", args["alarmId"] as String)
            put("hour", (args["hour"] as Number).toInt())
            put("minute", (args["minute"] as Number).toInt())
            put("repeatDays", JSONArray((args["repeatDays"] as List<*>).map { (it as Number).toInt() }))
            put("toneUri", args["toneUri"] as String)
            put("missionType", args["missionType"] as String)
            put("difficulty", (args["difficulty"] as Number).toInt())
            put("triggerAtMillis", (args["triggerAtMillis"] as Number).toLong())
            put("isStrictMode", args["isStrictMode"] as Boolean)
        }
    }

    private fun getStoredAlarms(context: Context): JSONArray {
        val prefs = context.getSharedPreferences(AlarmConstants.PREF_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(AlarmConstants.PREF_ALARMS, "[]") ?: "[]"
        return JSONArray(raw)
    }

    private fun saveStoredAlarms(context: Context, array: JSONArray) {
        context.getSharedPreferences(AlarmConstants.PREF_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(AlarmConstants.PREF_ALARMS, array.toString())
            .apply()
    }

    private fun refreshWidget(context: Context) {
        val alarms = getStoredAlarms(context)
        val now = System.currentTimeMillis()
        var nearest: Long? = null
        for (i in 0 until alarms.length()) {
            val obj = alarms.optJSONObject(i) ?: continue
            val t = obj.optLong("triggerAtMillis", 0)
            if (t > now && (nearest == null || t < nearest!!)) nearest = t
        }
        val label = if (nearest != null) {
            val cal = Calendar.getInstance().apply { timeInMillis = nearest!! }
            val h = cal.get(Calendar.HOUR).let { if (it == 0) 12 else it }
            val m = cal.get(Calendar.MINUTE).toString().padStart(2, '0')
            val amPm = if (cal.get(Calendar.AM_PM) == Calendar.AM) "AM" else "PM"
            "$h:$m $amPm"
        } else null
        WakeyWidgetProvider.refresh(context, label)
    }

    private fun computeNextTrigger(
        existingTrigger: Long,
        hour: Int,
        minute: Int,
        repeatDays: List<Int>
    ): Long {
        val now = System.currentTimeMillis()
        if (existingTrigger > now) {
            return existingTrigger
        }
        val base = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (repeatDays.isEmpty()) {
            if (base.timeInMillis <= now) {
                base.add(Calendar.DAY_OF_YEAR, 1)
            }
            return base.timeInMillis
        }
        for (offset in 0..7) {
            val candidate = Calendar.getInstance().apply {
                timeInMillis = base.timeInMillis
                add(Calendar.DAY_OF_YEAR, offset)
            }
            val weekday = ((candidate.get(Calendar.DAY_OF_WEEK) + 5) % 7) + 1
            if (repeatDays.contains(weekday) && candidate.timeInMillis > now) {
                return candidate.timeInMillis
            }
        }
        base.add(Calendar.DAY_OF_YEAR, 1)
        return base.timeInMillis
    }
}


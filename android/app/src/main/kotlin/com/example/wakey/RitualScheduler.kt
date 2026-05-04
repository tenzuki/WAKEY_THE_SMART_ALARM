package com.example.wakey

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

object RitualScheduler {
    fun scheduleRitual(context: Context, ritualId: String, title: String, triggerAtMillis: Long) {
        val intent = Intent(context, RitualBroadcastReceiver::class.java).apply {
            putExtra("ritualId", ritualId)
            putExtra("title", title)
            putExtra("triggerAtMillis", triggerAtMillis)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            ritualId.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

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
    }

    fun cancelRitual(context: Context, ritualId: String) {
        val intent = Intent(context, RitualBroadcastReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            ritualId.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val alarmManager = context.getSystemService(AlarmManager::class.java)
        alarmManager.cancel(pendingIntent)
    }
}

package com.example.wakey

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews

class WakeyWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    private fun updateWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int
    ) {
        val prefs: SharedPreferences = context.getSharedPreferences(
            WIDGET_PREFS,
            Context.MODE_PRIVATE
        )
        val nextAlarm = prefs.getString(KEY_NEXT_ALARM, null)

        val views = RemoteViews(context.packageName, R.layout.wakey_widget)

        if (nextAlarm != null) {
            views.setTextViewText(R.id.widget_alarm_time, nextAlarm)
            views.setTextViewText(R.id.widget_label, "Next Alarm")
        } else {
            views.setTextViewText(R.id.widget_alarm_time, "--:--")
            views.setTextViewText(R.id.widget_label, "No alarm set")
        }

        // Tap opens the app
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    companion object {
        const val WIDGET_PREFS = "wakey_widget_prefs"
        const val KEY_NEXT_ALARM = "next_alarm_time"

        /** Call this from AlarmScheduler after scheduling to refresh all widgets. */
        fun refresh(context: Context, nextAlarmTime: String?) {
            val prefs = context.getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
            prefs.edit().putString(KEY_NEXT_ALARM, nextAlarmTime).apply()

            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, WakeyWidgetProvider::class.java)
            )
            val provider = WakeyWidgetProvider()
            provider.onUpdate(context, manager, ids)
        }
    }
}

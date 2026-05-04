package com.example.wakey

object AlarmConstants {
    const val PREF_NAME = "wakey_alarm_store"
    const val PREF_ALARMS = "alarms_json"

    const val EXTRA_ALARM_ID = "alarm_id"
    const val EXTRA_RITUAL_ID = "ritual_id"
    const val EXTRA_HOUR = "hour"
    const val EXTRA_MINUTE = "minute"
    const val EXTRA_REPEAT_DAYS = "repeat_days"
    const val EXTRA_TONE_URI = "tone_uri"
    const val EXTRA_MISSION_TYPE = "mission_type"
    const val EXTRA_DIFFICULTY = "difficulty"
    const val EXTRA_TRIGGER_AT_MILLIS = "trigger_at_millis"
    const val EXTRA_IS_STRICT_MODE = "is_strict_mode"
    const val EXTRA_STARTED_AT = "started_at"

    const val NOTIFICATION_CHANNEL_ID = "wakey_alarm_channel"
    const val NOTIFICATION_CHANNEL_NAME = "Wakey Alarm"
}

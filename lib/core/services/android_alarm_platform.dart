import 'package:flutter/services.dart';
import 'package:wakey/data/models/alarm_model.dart';

typedef AlarmTriggeredCallback =
    void Function(String alarmId, int triggerAtMillis);
typedef RitualTriggeredCallback =
    void Function(String ritualId, int triggerAtMillis);

class AndroidAlarmPlatform {
  static const MethodChannel _channel = MethodChannel('wakey/alarm');

  static void initializeListeners({
    required AlarmTriggeredCallback onAlarmTriggered,
    required RitualTriggeredCallback onRitualTriggered,
  }) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'alarmTriggered') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        onAlarmTriggered(
          args['alarmId'] as String,
          args['triggerAtMillis'] as int,
        );
      } else if (call.method == 'ritualTriggered') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        onRitualTriggered(
          args['ritualId'] as String,
          args['triggerAtMillis'] as int,
        );
      }
    });
  }

  static Future<void> scheduleAlarm({
    required AlarmModel alarm,
    required int triggerAtMillis,
    int difficulty = 1,
    bool isStrictMode = true,
  }) async {
    await _channel.invokeMethod('scheduleAlarm', {
      'alarmId': alarm.id,
      'hour': alarm.hour,
      'minute': alarm.minute,
      'repeatDays': alarm.repeatDays,
      'toneUri': alarm.toneUri,
      'missionType': alarm.missionType.name,
      'difficulty': difficulty,
      'triggerAtMillis': triggerAtMillis,
      'isStrictMode': isStrictMode,
    });
  }

  static Future<void> cancelAlarm(String alarmId) async {
    await _channel.invokeMethod('cancelAlarm', {'alarmId': alarmId});
  }

  static Future<Map<String, dynamic>?> getInitialAlarmTrigger() async {
    final result = await _channel.invokeMethod('getInitialAlarmTrigger');
    if (result == null) {
      return null;
    }
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<void> clearInitialTrigger() async {
    await _channel.invokeMethod('clearInitialAlarmTrigger');
  }

  static Future<Map<String, dynamic>?> getInitialRitualTrigger() async {
    final result = await _channel.invokeMethod('getInitialRitualTrigger');
    if (result == null) {
      return null;
    }
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<void> clearInitialRitualTrigger() async {
    await _channel.invokeMethod('clearInitialRitualTrigger');
  }

  static Future<void> stopAlarmService() async {
    await _channel.invokeMethod('stopAlarmService');
  }

  static Future<bool> requestExactAlarmPermission() async {
    final granted = await _channel.invokeMethod<bool>(
      'requestExactAlarmPermission',
    );
    return granted ?? false;
  }

  static Future<bool> requestNotificationPermission() async {
    final granted = await _channel.invokeMethod<bool>(
      'requestNotificationPermission',
    );
    return granted ?? false;
  }

  static Future<void> openNotificationSettings() async {
    await _channel.invokeMethod('openNotificationSettings');
  }

  static Future<void> openBatteryOptimizationSettings() async {
    await _channel.invokeMethod('openBatteryOptimizationSettings');
  }

  static Future<void> openFullScreenIntentSettings() async {
    await _channel.invokeMethod('openFullScreenIntentSettings');
  }

  static Future<Map<String, dynamic>> getAlarmReliabilityStatus() async {
    final result = await _channel.invokeMethod('getAlarmReliabilityStatus');
    if (result == null) {
      return {
        'exactAlarmEnabled': false,
        'batteryOptimizationIgnored': false,
        'notificationsEnabled': false,
        'fullScreenIntentEnabled': false,
      };
    }
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<void> scheduleRitual({
    required String ritualId,
    required String title,
    required int triggerAtMillis,
  }) async {
    await _channel.invokeMethod('scheduleRitual', {
      'ritualId': ritualId,
      'title': title,
      'triggerAtMillis': triggerAtMillis,
    });
  }

  static Future<void> cancelRitual(String ritualId) async {
    await _channel.invokeMethod('cancelRitual', {'ritualId': ritualId});
  }

  static Future<void> previewAlarmAudio(String toneUri) async {
    await _channel.invokeMethod('previewAlarmAudio', {'toneUri': toneUri});
  }

  static Future<void> stopPreviewAudio() async {
    await _channel.invokeMethod('stopPreviewAudio');
  }
}

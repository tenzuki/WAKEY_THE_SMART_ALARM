import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/services/android_alarm_platform.dart';
import 'package:wakey/data/local/alarm_repository.dart';
import 'package:wakey/data/local/stats_repository.dart';
import 'package:wakey/data/models/alarm_model.dart';
import 'package:wakey/data/models/alarm_session.dart';
import 'package:wakey/data/models/personality_state.dart';
import 'package:wakey/features/stats/stats_controller.dart';
import 'package:wakey/features/settings/settings_controller.dart';

final alarmRepositoryProvider = Provider<AlarmRepository>((ref) {
  return AlarmRepository();
});

class AlarmState {
  const AlarmState({
    required this.alarms,
    required this.isLoading,
    this.activeSession,
  });

  final List<AlarmModel> alarms;
  final bool isLoading;
  final AlarmSession? activeSession;

  AlarmModel? get activeAlarm => alarms
      .where((a) => a.id == activeSession?.alarmId)
      .cast<AlarmModel?>()
      .firstWhere((a) => a != null, orElse: () => null);

  AlarmState copyWith({
    List<AlarmModel>? alarms,
    bool? isLoading,
    AlarmSession? activeSession,
    bool clearSession = false,
  }) {
    return AlarmState(
      alarms: alarms ?? this.alarms,
      isLoading: isLoading ?? this.isLoading,
      activeSession: clearSession
          ? null
          : (activeSession ?? this.activeSession),
    );
  }
}

final alarmControllerProvider =
    StateNotifierProvider<AlarmController, AlarmState>((ref) {
      return AlarmController(
        alarmRepository: ref.read(alarmRepositoryProvider),
        statsRepository: ref.read(statsRepositoryProvider),
        ref: ref,
      );
    });

class AlarmController extends StateNotifier<AlarmState> {
  AlarmController({
    required AlarmRepository alarmRepository,
    required StatsRepository statsRepository,
    required Ref ref,
  }) : _alarmRepository = alarmRepository,
       _statsRepository = statsRepository,
       _ref = ref,
       super(const AlarmState(alarms: [], isLoading: true));

  final AlarmRepository _alarmRepository;
  final StatsRepository _statsRepository;
  final Ref _ref;

  Future<void> bootstrap() async {
    state = state.copyWith(isLoading: true);
    final alarms = await _alarmRepository.getAll();
    final session = await _statsRepository.loadSession();
    state = state.copyWith(
      alarms: alarms,
      isLoading: false,
      activeSession: session,
    );

    final initialTrigger = await AndroidAlarmPlatform.getInitialAlarmTrigger();
    if (initialTrigger != null) {
      await startAlarmSession(
        alarmId: initialTrigger['alarmId'] as String,
        triggerAtMillis: initialTrigger['triggerAtMillis'] as int,
      );
      await AndroidAlarmPlatform.clearInitialTrigger();
    }
  }

  Future<void> upsertAlarm(AlarmModel alarm) async {
    final nextAlarm = alarm.copyWith(
      lastScheduledMillis: _nextOccurrenceMillis(alarm),
    );
    await _alarmRepository.save(nextAlarm);
    if (nextAlarm.isEnabled) {
      final settings = _ref.read(settingsControllerProvider);
      await AndroidAlarmPlatform.scheduleAlarm(
        alarm: nextAlarm,
        triggerAtMillis: nextAlarm.lastScheduledMillis!,
        isStrictMode: settings.strictMode,
      );
    } else {
      await AndroidAlarmPlatform.cancelAlarm(nextAlarm.id);
    }
    await _reload();
  }

  Future<void> toggleAlarm(String alarmId, bool enabled) async {
    final alarm = await _alarmRepository.findById(alarmId);
    if (alarm == null) {
      return;
    }
    final updated = alarm.copyWith(
      isEnabled: enabled,
      lastScheduledMillis: enabled ? _nextOccurrenceMillis(alarm) : null,
    );
    await _alarmRepository.save(updated);
    if (enabled) {
      final settings = _ref.read(settingsControllerProvider);
      await AndroidAlarmPlatform.scheduleAlarm(
        alarm: updated,
        triggerAtMillis: updated.lastScheduledMillis!,
        isStrictMode: settings.strictMode,
      );
    } else {
      await AndroidAlarmPlatform.cancelAlarm(alarmId);
    }
    await _reload();
  }

  Future<void> deleteAlarm(String alarmId) async {
    await AndroidAlarmPlatform.cancelAlarm(alarmId);
    await _alarmRepository.delete(alarmId);
    await _reload();
  }

  Future<void> startAlarmSession({
    required String alarmId,
    required int triggerAtMillis,
  }) async {
    final alarm = await _alarmRepository.findById(alarmId);
    if (alarm == null) {
      return;
    }
    if (alarm.repeatDays.isNotEmpty && alarm.isEnabled) {
      final nextTrigger = _nextOccurrenceMillis(
        alarm,
        from: DateTime.now().add(const Duration(minutes: 1)),
      );
      final updated = alarm.copyWith(lastScheduledMillis: nextTrigger);
      await _alarmRepository.save(updated);
      final settings = _ref.read(settingsControllerProvider);
      await AndroidAlarmPlatform.scheduleAlarm(
        alarm: updated,
        triggerAtMillis: nextTrigger,
        isStrictMode: settings.strictMode,
      );
    }
    final session = AlarmSession(
      alarmId: alarmId,
      triggerAtMillis: triggerAtMillis,
      personality: PersonalityState.calm,
    );
    await _statsRepository.saveSession(session);
    await _reload(activeSession: session);
  }

  Future<void> completeMission() async {
    await AndroidAlarmPlatform.stopAlarmService();
    await _statsRepository.clearSession();
    await _ref.read(statsControllerProvider.notifier).recordOnTimeWake();
    state = state.copyWith(clearSession: true);
  }

  Future<void> markMissed() async {
    await _ref.read(statsControllerProvider.notifier).recordMissed();
    await _statsRepository.clearSession();
    state = state.copyWith(clearSession: true);
  }

  int _nextOccurrenceMillis(AlarmModel alarm, {DateTime? from}) {
    final now = from ?? DateTime.now();
    final base = DateTime(
      now.year,
      now.month,
      now.day,
      alarm.hour,
      alarm.minute,
    );
    if (alarm.repeatDays.isEmpty) {
      return (base.isAfter(now) ? base : base.add(const Duration(days: 1)))
          .millisecondsSinceEpoch;
    }
    for (var dayOffset = 0; dayOffset < 8; dayOffset++) {
      final candidate = base.add(Duration(days: dayOffset));
      final candidateWeekday = candidate.weekday;
      final isAllowed = alarm.repeatDays.contains(candidateWeekday);
      if (!isAllowed) {
        continue;
      }
      if (candidate.isAfter(now)) {
        return candidate.millisecondsSinceEpoch;
      }
    }
    return base.add(const Duration(days: 1)).millisecondsSinceEpoch;
  }

  Future<void> _reload({AlarmSession? activeSession}) async {
    final alarms = await _alarmRepository.getAll();
    state = state.copyWith(alarms: alarms, activeSession: activeSession);
  }
}

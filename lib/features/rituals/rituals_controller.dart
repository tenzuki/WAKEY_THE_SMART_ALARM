import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/data/local/rituals_repository.dart';
import 'package:intl/intl.dart';
import 'package:wakey/core/services/android_alarm_platform.dart';
import 'package:wakey/data/models/ritual_model.dart';

final ritualsRepositoryProvider = Provider<RitualsRepository>((ref) {
  return RitualsRepository();
});

final ritualsControllerProvider =
    StateNotifierProvider<RitualsController, List<RitualModel>>((ref) {
  return RitualsController(ref.read(ritualsRepositoryProvider), ref);
});

/// Exposes the number of consecutive days all rituals were completed.
final ritualStreakProvider = StateProvider<int>((ref) => 0);

class RitualsController extends StateNotifier<List<RitualModel>> {
  RitualsController(this._repository, this._ref) : super([]) {
    _load();
  }

  final RitualsRepository _repository;
  final Ref _ref;

  Future<void> _load() async {
    final rituals = await _repository.getRituals();
    final lastDate = _repository.getLastDateIso();
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);

    if (lastDate != todayStr) {
      // Check if all rituals were done yesterday — if so, maintain streak
      final allDone = rituals.isNotEmpty && rituals.every((r) => r.done);
      if (allDone) {
        final currentStreak = _repository.getRitualStreak();
        await _repository.setRitualStreak(currentStreak + 1);
        await _repository.setLastCompletedDateIso(todayStr);
      } else if (lastDate.isNotEmpty) {
        // Check if we missed a day
        final last = DateTime.tryParse(lastDate);
        final today = DateTime.tryParse(todayStr);
        if (last != null && today != null) {
          final gap = today.difference(last).inDays;
          if (gap > 1) {
            // Missed a day — reset streak
            await _repository.setRitualStreak(0);
          }
        }
      }

      // Midnight reset — clear done flags
      for (int i = 0; i < rituals.length; i++) {
        rituals[i] = rituals[i].copyWith(done: false);
        await _repository.saveRitual(rituals[i]);
      }
      await _repository.setLastDateIso(todayStr);
    }
    state = rituals;
    // Sync streak into provider
    _ref.read(ritualStreakProvider.notifier).state = _repository.getRitualStreak();
  }

  Future<void> addRitual(String title, String time) async {
    final ritual = RitualModel(title: title, time: time);
    await _repository.saveRitual(ritual);
    state = [...state, ritual];

    await _scheduleNativeRitual(ritual);
  }

  Future<void> updateRitual({
    required String id,
    required String title,
    required String time,
  }) async {
    final index = state.indexWhere((r) => r.id == id);
    if (index == -1) {
      return;
    }
    final updated = state[index].copyWith(title: title, time: time, done: false);
    await _repository.saveRitual(updated);
    final next = [...state];
    next[index] = updated;
    state = next;
    await AndroidAlarmPlatform.cancelRitual(id);
    await _scheduleNativeRitual(updated);
  }

  /// Called by [RitualRingingScreen] after the user slides DONE.
  Future<void> completeRitual(String id) async {
    final index = state.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final updated = state[index].copyWith(done: true);
    await _repository.saveRitual(updated);
    final newState = [...state];
    newState[index] = updated;
    state = newState;

    // Check if all rituals are now done — update streak
    if (newState.isNotEmpty && newState.every((r) => r.done)) {
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      final lastCompleted = _repository.getLastCompletedDateIso();
      if (lastCompleted != todayStr) {
        final last = lastCompleted.isEmpty ? null : DateTime.tryParse(lastCompleted);
        final today = DateTime.tryParse(todayStr)!;
        final gap = last == null ? null : today.difference(last).inDays;
        final currentStreak = _repository.getRitualStreak();
        final newStreak = (gap == 1) ? currentStreak + 1 : 1;
        await _repository.setRitualStreak(newStreak);
        await _repository.setLastCompletedDateIso(todayStr);
        _ref.read(ritualStreakProvider.notifier).state = newStreak;
      }
    }
  }

  Future<void> toggleRitual(String id) async {
    final index = state.indexWhere((r) => r.id == id);
    if (index != -1) {
      final updated = state[index].copyWith(done: !state[index].done);
      await _repository.saveRitual(updated);
      final newState = [...state];
      newState[index] = updated;
      state = newState;
    }
  }

  Future<void> removeRitual(String id) async {
    await _repository.deleteRitual(id);
    state = state.where((r) => r.id != id).toList();
    await AndroidAlarmPlatform.cancelRitual(id);
  }

  int get ritualStreak => _repository.getRitualStreak();

  int _computeRitualTrigger(String timeStr) {
    try {
      final dt = DateFormat('hh : mm a').parse(timeStr);
      final now = DateTime.now();
      var scheduled = DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      return scheduled.millisecondsSinceEpoch;
    } catch (e) {
      return DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch;
    }
  }

  Future<void> _scheduleNativeRitual(RitualModel ritual) async {
    final triggerAtMillis = _computeRitualTrigger(ritual.time);
    await AndroidAlarmPlatform.scheduleRitual(
      ritualId: ritual.id,
      title: ritual.title,
      triggerAtMillis: triggerAtMillis,
    );
  }
}

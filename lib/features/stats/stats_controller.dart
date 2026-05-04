import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/data/local/stats_repository.dart';
import 'package:wakey/data/models/user_stats_model.dart';

final statsRepositoryProvider = Provider<StatsRepository>((ref) {
  return StatsRepository();
});

final statsControllerProvider =
    StateNotifierProvider<StatsController, UserStatsModel>((ref) {
      return StatsController(ref.read(statsRepositoryProvider));
    });

class StatsController extends StateNotifier<UserStatsModel> {
  StatsController(this._repository) : super(UserStatsModel.initial()) {
    load();
  }

  final StatsRepository _repository;

  Future<void> load() async {
    state = await _repository.loadStats();
  }

  Future<void> recordOnTimeWake() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = state.lastWakeDateIso.isEmpty
        ? null
        : DateTime.tryParse(state.lastWakeDateIso);
    final dayGap = last == null ? null : today.difference(last).inDays;
    final weekly = [...state.weeklyOnTime];
    weekly[now.weekday - 1] = 1;
    final monthly = [...state.monthlyOnTime];
    monthly[now.day - 1] = 1;
    final next = state.copyWith(
      streakDays: dayGap == 1 ? state.streakDays + 1 : 1,
      totalOnTime: state.totalOnTime + 1,
      respectLevel: (state.respectLevel + 3).clamp(0, 100),
      weeklyOnTime: weekly,
      monthlyOnTime: monthly,
      lastWakeDateIso: today.toIso8601String(),
    );
    state = next;
    await _repository.saveStats(next);
  }

  Future<void> recordSleepRating(int rating) async {
    final now = DateTime.now();
    final ratings = [...state.sleepRatings];
    ratings[now.weekday - 1] = rating.clamp(1, 5);
    final next = state.copyWith(sleepRatings: ratings);
    state = next;
    await _repository.saveStats(next);
  }

  Future<void> recordSnooze() async {
    final next = state.copyWith(
      totalSnoozes: state.totalSnoozes + 1,
      respectLevel: (state.respectLevel - 4).clamp(0, 100),
    );
    state = next;
    await _repository.saveStats(next);
  }

  Future<void> recordMissed() async {
    final next = state.copyWith(
      streakDays: 0,
      respectLevel: (state.respectLevel - 8).clamp(0, 100),
    );
    state = next;
    await _repository.saveStats(next);
  }
}

import 'package:wakey/data/local/hive_storage.dart';
import 'package:wakey/data/models/alarm_session.dart';
import 'package:wakey/data/models/user_stats_model.dart';

class StatsRepository {
  static const _statsKey = 'stats';
  static const _sessionKey = 'active_session';

  Future<UserStatsModel> loadStats() async {
    final raw = HiveStorage.statsBox().get(_statsKey);
    if (raw == null) {
      final initial = UserStatsModel.initial();
      await saveStats(initial);
      return initial;
    }
    return UserStatsModel.fromMap(raw);
  }

  Future<void> saveStats(UserStatsModel stats) async {
    await HiveStorage.statsBox().put(_statsKey, stats.toMap());
  }

  Future<AlarmSession?> loadSession() async {
    final raw = HiveStorage.sessionBox().get(_sessionKey);
    return raw == null ? null : AlarmSession.fromMap(raw);
  }

  Future<void> saveSession(AlarmSession session) async {
    await HiveStorage.sessionBox().put(_sessionKey, session.toMap());
  }

  Future<void> clearSession() async {
    await HiveStorage.sessionBox().delete(_sessionKey);
  }
}

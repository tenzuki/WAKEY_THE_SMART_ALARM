import 'package:wakey/data/local/hive_storage.dart';
import 'package:wakey/data/models/ritual_model.dart';

class RitualsRepository {
  final _box = HiveStorage.ritualsBox();
  static const _lastDateKey = 'last_date';
  static const _streakKey = 'ritual_streak';
  static const _lastCompletedKey = 'last_completed_date';

  Future<List<RitualModel>> getRituals() async {
    final List<RitualModel> rituals = [];
    final reservedKeys = {_lastDateKey, _streakKey, _lastCompletedKey};
    for (final key in _box.keys) {
      if (reservedKeys.contains(key)) continue;
      final map = _box.get(key);
      if (map != null) {
        rituals.add(RitualModel.fromMap(map));
      }
    }
    return rituals;
  }

  Future<void> saveRitual(RitualModel ritual) async {
    await _box.put(ritual.id, ritual.toMap());
  }

  Future<void> deleteRitual(String id) async {
    await _box.delete(id);
  }

  String getLastDateIso() {
    return _box.get(_lastDateKey)?['value'] as String? ?? '';
  }

  Future<void> setLastDateIso(String iso) async {
    await _box.put(_lastDateKey, {'value': iso});
  }

  int getRitualStreak() {
    return _box.get(_streakKey)?['value'] as int? ?? 0;
  }

  Future<void> setRitualStreak(int streak) async {
    await _box.put(_streakKey, {'value': streak});
  }

  String getLastCompletedDateIso() {
    return _box.get(_lastCompletedKey)?['value'] as String? ?? '';
  }

  Future<void> setLastCompletedDateIso(String iso) async {
    await _box.put(_lastCompletedKey, {'value': iso});
  }
}

import 'package:wakey/data/local/hive_storage.dart';
import 'package:wakey/data/models/alarm_model.dart';

class AlarmRepository {
  Future<List<AlarmModel>> getAll() async {
    final alarms = HiveStorage.alarmsBox().values
        .map((raw) => AlarmModel.fromMap(raw))
        .toList();
    alarms.sort((a, b) => a.timeLabel.compareTo(b.timeLabel));
    return alarms;
  }

  Future<void> save(AlarmModel alarm) async {
    await HiveStorage.alarmsBox().put(alarm.id, alarm.toMap());
  }

  Future<void> delete(String alarmId) async {
    await HiveStorage.alarmsBox().delete(alarmId);
  }

  Future<AlarmModel?> findById(String alarmId) async {
    final raw = HiveStorage.alarmsBox().get(alarmId);
    return raw == null ? null : AlarmModel.fromMap(raw);
  }
}

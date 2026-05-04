import 'package:hive_flutter/hive_flutter.dart';

class HiveStorage {
  static const _alarmsBox = 'alarms_box';
  static const _statsBox = 'stats_box';
  static const _sessionBox = 'session_box';
  static const _ritualsBox = 'rituals_box';
  static const _settingsBox = 'settings_box';

  static Future<void> ensureInitialized() async {
    await Hive.openBox<Map>(_alarmsBox);
    await Hive.openBox<Map>(_statsBox);
    await Hive.openBox<Map>(_sessionBox);
    await Hive.openBox<Map>(_ritualsBox);
    await Hive.openBox<Map>(_settingsBox);
  }

  static Box<Map> alarmsBox() => Hive.box<Map>(_alarmsBox);
  static Box<Map> statsBox() => Hive.box<Map>(_statsBox);
  static Box<Map> sessionBox() => Hive.box<Map>(_sessionBox);
  static Box<Map> ritualsBox() => Hive.box<Map>(_ritualsBox);
  static Box<Map> settingsBox() => Hive.box<Map>(_settingsBox);
}

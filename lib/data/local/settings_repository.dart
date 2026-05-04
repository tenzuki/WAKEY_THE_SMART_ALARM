import 'package:wakey/data/local/hive_storage.dart';
import 'package:wakey/data/models/settings_model.dart';

class SettingsRepository {
  final _box = HiveStorage.settingsBox();
  static const _settingsKey = 'app_settings';

  Future<SettingsModel> getSettings() async {
    final map = _box.get(_settingsKey);
    if (map != null) {
      return SettingsModel.fromMap(map);
    }
    return const SettingsModel();
  }

  Future<void> saveSettings(SettingsModel settings) async {
    await _box.put(_settingsKey, settings.toMap());
  }
}

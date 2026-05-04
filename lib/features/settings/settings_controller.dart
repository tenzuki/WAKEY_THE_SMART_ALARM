import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/data/local/settings_repository.dart';
import 'package:wakey/data/models/settings_model.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository();
});

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, SettingsModel>((ref) {
  return SettingsController(ref.read(settingsRepositoryProvider));
});

class SettingsController extends StateNotifier<SettingsModel> {
  SettingsController(this._repository) : super(const SettingsModel()) {
    _load();
  }

  final SettingsRepository _repository;

  Future<void> _load() async {
    state = await _repository.getSettings();
  }

  Future<void> toggleNotifications(bool value) async {
    final updated = state.copyWith(notificationsEnabled: value);
    await _repository.saveSettings(updated);
    state = updated;
  }

  Future<void> toggleStrictMode(bool value) async {
    final updated = state.copyWith(strictMode: value);
    await _repository.saveSettings(updated);
    state = updated;
  }

  Future<void> toggleDarkTheme(bool value) async {
    final updated = state.copyWith(darkTheme: value);
    await _repository.saveSettings(updated);
    state = updated;
  }

  Future<void> setDefaultTone(String toneUri) async {
    final updated = state.copyWith(defaultTone: toneUri);
    await _repository.saveSettings(updated);
    state = updated;
  }

  Future<void> setDefaultMissionType(String missionType) async {
    final updated = state.copyWith(defaultMissionType: missionType);
    await _repository.saveSettings(updated);
    state = updated;
  }

  Future<void> setDefaultDifficulty(int difficulty) async {
    final updated = state.copyWith(defaultDifficulty: difficulty);
    await _repository.saveSettings(updated);
    state = updated;
  }

  Future<void> toggleVibration(bool enabled) async {
    final updated = state.copyWith(vibrationEnabled: enabled);
    await _repository.saveSettings(updated);
    state = updated;
  }

  Future<void> markReliabilityOnboardingCompleted() async {
    if (state.reliabilityOnboardingCompleted) {
      return;
    }
    final updated = state.copyWith(reliabilityOnboardingCompleted: true);
    await _repository.saveSettings(updated);
    state = updated;
  }
}

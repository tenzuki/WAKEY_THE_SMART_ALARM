class SettingsModel {
  const SettingsModel({
    this.notificationsEnabled = true,
    this.strictMode = true,
    this.darkTheme = true,
    this.defaultTone = 'raw/grandma_mild',
    this.defaultMissionType = 'math',
    this.defaultDifficulty = 1,
    this.vibrationEnabled = true,
    this.reliabilityOnboardingCompleted = false,
  });

  final bool notificationsEnabled;
  final bool strictMode;
  final bool darkTheme;
  final String defaultTone;
  final String defaultMissionType;
  final int defaultDifficulty;
  final bool vibrationEnabled;
  final bool reliabilityOnboardingCompleted;

  SettingsModel copyWith({
    bool? notificationsEnabled,
    bool? strictMode,
    bool? darkTheme,
    String? defaultTone,
    String? defaultMissionType,
    int? defaultDifficulty,
    bool? vibrationEnabled,
    bool? reliabilityOnboardingCompleted,
  }) {
    return SettingsModel(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      strictMode: strictMode ?? this.strictMode,
      darkTheme: darkTheme ?? this.darkTheme,
      defaultTone: defaultTone ?? this.defaultTone,
      defaultMissionType: defaultMissionType ?? this.defaultMissionType,
      defaultDifficulty: defaultDifficulty ?? this.defaultDifficulty,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      reliabilityOnboardingCompleted:
          reliabilityOnboardingCompleted ?? this.reliabilityOnboardingCompleted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'notificationsEnabled': notificationsEnabled,
      'strictMode': strictMode,
      'darkTheme': darkTheme,
      'defaultTone': defaultTone,
      'defaultMissionType': defaultMissionType,
      'defaultDifficulty': defaultDifficulty,
      'vibrationEnabled': vibrationEnabled,
      'reliabilityOnboardingCompleted': reliabilityOnboardingCompleted,
    };
  }

  factory SettingsModel.fromMap(Map map) {
    return SettingsModel(
      notificationsEnabled: map['notificationsEnabled'] as bool? ?? true,
      strictMode: map['strictMode'] as bool? ?? true,
      darkTheme: map['darkTheme'] as bool? ?? true,
      defaultTone: map['defaultTone'] as String? ?? 'raw/grandma_mild',
      defaultMissionType: map['defaultMissionType'] as String? ?? 'math',
      defaultDifficulty: map['defaultDifficulty'] as int? ?? 1,
      vibrationEnabled: map['vibrationEnabled'] as bool? ?? true,
      reliabilityOnboardingCompleted:
          map['reliabilityOnboardingCompleted'] as bool? ?? false,
    );
  }
}

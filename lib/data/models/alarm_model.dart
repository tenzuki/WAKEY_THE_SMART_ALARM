import 'package:uuid/uuid.dart';
import 'package:wakey/data/models/mission_type.dart';

class AlarmModel {
  AlarmModel({
    required this.id,
    required this.hour,
    required this.minute,
    required this.repeatDays,
    required this.isEnabled,
    required this.missionType,
    required this.toneUri,
    required this.baseDifficulty,
    required this.message,
    this.label = '',
    this.lastScheduledMillis,
  });

  factory AlarmModel.createDefault() => AlarmModel(
    id: const Uuid().v4(),
    hour: 7,
    minute: 0,
    repeatDays: const [],
    isEnabled: true,
    missionType: MissionType.math,
    toneUri: 'raw/grandma_mild',
    baseDifficulty: 1,
    message: '',
    label: '',
  );

  factory AlarmModel.fromMap(Map<dynamic, dynamic> map) => AlarmModel(
    id: map['id'] as String,
    hour: map['hour'] as int,
    minute: map['minute'] as int,
    repeatDays: (map['repeatDays'] as List).cast<int>(),
    isEnabled: map['isEnabled'] as bool,
    missionType: MissionType.values.firstWhere(
      (element) => element.name == map['missionType'],
      orElse: () => MissionType.math,
    ),
    toneUri: _normalizeToneUri(map['toneUri'] as String?),
    baseDifficulty: map['baseDifficulty'] as int? ?? 1,
    message: map['message'] as String? ?? '',
    label: map['label'] as String? ?? '',
    lastScheduledMillis: map['lastScheduledMillis'] as int?,
  );

  final String id;
  final int hour;
  final int minute;
  final List<int> repeatDays;
  final bool isEnabled;
  final MissionType missionType;
  final String toneUri;
  final int baseDifficulty;
  final String message;
  final String label;
  final int? lastScheduledMillis;

  AlarmModel copyWith({
    int? hour,
    int? minute,
    List<int>? repeatDays,
    bool? isEnabled,
    MissionType? missionType,
    String? toneUri,
    int? baseDifficulty,
    String? message,
    String? label,
    int? lastScheduledMillis,
  }) {
    return AlarmModel(
      id: id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      repeatDays: repeatDays ?? this.repeatDays,
      isEnabled: isEnabled ?? this.isEnabled,
      missionType: missionType ?? this.missionType,
      toneUri: toneUri ?? this.toneUri,
      baseDifficulty: baseDifficulty ?? this.baseDifficulty,
      message: message ?? this.message,
      label: label ?? this.label,
      lastScheduledMillis: lastScheduledMillis ?? this.lastScheduledMillis,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'hour': hour,
    'minute': minute,
    'repeatDays': repeatDays,
    'isEnabled': isEnabled,
    'missionType': missionType.name,
    'toneUri': _normalizeToneUri(toneUri),
    'baseDifficulty': baseDifficulty,
    'message': message,
    'label': label,
    'lastScheduledMillis': lastScheduledMillis,
  };

  String get timeLabel {
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final suffix = hour >= 12 ? 'PM' : 'AM';
    final h = displayHour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m $suffix';
  }

  static String _normalizeToneUri(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) {
      return 'raw/grandma_mild';
    }
    if (raw.startsWith('raw/') || raw.contains('://')) {
      return raw;
    }
    return 'raw/$raw';
  }
}

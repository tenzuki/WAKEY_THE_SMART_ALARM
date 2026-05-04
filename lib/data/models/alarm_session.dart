import 'package:wakey/data/models/personality_state.dart';

class AlarmSession {
  AlarmSession({
    required this.alarmId,
    required this.triggerAtMillis,
    required this.personality,
  });

  factory AlarmSession.fromMap(Map<dynamic, dynamic> map) => AlarmSession(
    alarmId: map['alarmId'] as String,
    triggerAtMillis: map['triggerAtMillis'] as int,
    personality: PersonalityState.values.firstWhere(
      (e) => e.name == map['personality'],
      orElse: () => PersonalityState.calm,
    ),
  );

  final String alarmId;
  final int triggerAtMillis;
  final PersonalityState personality;

  AlarmSession copyWith({PersonalityState? personality}) {
    return AlarmSession(
      alarmId: alarmId,
      triggerAtMillis: triggerAtMillis,
      personality: personality ?? this.personality,
    );
  }

  Map<String, dynamic> toMap() => {
    'alarmId': alarmId,
    'triggerAtMillis': triggerAtMillis,
    'personality': personality.name,
  };
}

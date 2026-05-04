class UserStatsModel {
  UserStatsModel({
    required this.streakDays,
    required this.totalOnTime,
    required this.totalSnoozes,
    required this.respectLevel,
    required this.weeklyOnTime,
    required this.lastWakeDateIso,
    List<int>? monthlyOnTime,
    List<int>? sleepRatings,
  })  : monthlyOnTime = monthlyOnTime ?? List<int>.filled(31, 0),
        sleepRatings = sleepRatings ?? List<int>.filled(7, 0);

  factory UserStatsModel.initial() => UserStatsModel(
    streakDays: 0,
    totalOnTime: 0,
    totalSnoozes: 0,
    respectLevel: 50,
    weeklyOnTime: List<int>.filled(7, 0),
    lastWakeDateIso: '',
  );

  factory UserStatsModel.fromMap(Map<dynamic, dynamic> map) => UserStatsModel(
    streakDays: map['streakDays'] as int? ?? 0,
    totalOnTime: map['totalOnTime'] as int? ?? 0,
    totalSnoozes: map['totalSnoozes'] as int? ?? 0,
    respectLevel: map['respectLevel'] as int? ?? 50,
    weeklyOnTime:
        (map['weeklyOnTime'] as List?)?.cast<int>() ?? List<int>.filled(7, 0),
    lastWakeDateIso: map['lastWakeDateIso'] as String? ?? '',
    monthlyOnTime:
        (map['monthlyOnTime'] as List?)?.cast<int>() ?? List<int>.filled(31, 0),
    sleepRatings:
        (map['sleepRatings'] as List?)?.cast<int>() ?? List<int>.filled(7, 0),
  );

  final int streakDays;
  final int totalOnTime;
  final int totalSnoozes;
  final int respectLevel;
  final List<int> weeklyOnTime;
  final String lastWakeDateIso;
  final List<int> monthlyOnTime;
  final List<int> sleepRatings;

  double get avgSleepRating {
    final nonZero = sleepRatings.where((r) => r > 0).toList();
    if (nonZero.isEmpty) return 0;
    return nonZero.reduce((a, b) => a + b) / nonZero.length;
  }

  UserStatsModel copyWith({
    int? streakDays,
    int? totalOnTime,
    int? totalSnoozes,
    int? respectLevel,
    List<int>? weeklyOnTime,
    String? lastWakeDateIso,
    List<int>? monthlyOnTime,
    List<int>? sleepRatings,
  }) {
    return UserStatsModel(
      streakDays: streakDays ?? this.streakDays,
      totalOnTime: totalOnTime ?? this.totalOnTime,
      totalSnoozes: totalSnoozes ?? this.totalSnoozes,
      respectLevel: respectLevel ?? this.respectLevel,
      weeklyOnTime: weeklyOnTime ?? this.weeklyOnTime,
      lastWakeDateIso: lastWakeDateIso ?? this.lastWakeDateIso,
      monthlyOnTime: monthlyOnTime ?? this.monthlyOnTime,
      sleepRatings: sleepRatings ?? this.sleepRatings,
    );
  }

  Map<String, dynamic> toMap() => {
    'streakDays': streakDays,
    'totalOnTime': totalOnTime,
    'totalSnoozes': totalSnoozes,
    'respectLevel': respectLevel,
    'weeklyOnTime': weeklyOnTime,
    'lastWakeDateIso': lastWakeDateIso,
    'monthlyOnTime': monthlyOnTime,
    'sleepRatings': sleepRatings,
  };
}

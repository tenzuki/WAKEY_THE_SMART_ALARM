enum MissionType {
  math,
  shake,
  memorySequence;

  String get label => switch (this) {
    MissionType.math => 'Math Mission',
    MissionType.shake => 'Shake Mission',
    MissionType.memorySequence => 'Memory Sequence',
  };
}

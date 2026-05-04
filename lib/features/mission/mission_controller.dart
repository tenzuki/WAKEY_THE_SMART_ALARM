import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:wakey/data/models/mission_type.dart';

class MissionState {
  const MissionState({
    required this.type,
    required this.difficulty,
    required this.mathQuestion,
    required this.mathAnswer,
    required this.shakeTarget,
    required this.shakeProgress,
    required this.sequenceTarget,
    required this.sequenceProgress,
    required this.isShowingSequence,
    this.activeSequenceNode,
    required this.completed,
  });

  factory MissionState.initial() => const MissionState(
    type: MissionType.math,
    difficulty: 1,
    mathQuestion: '',
    mathAnswer: 0,
    shakeTarget: 20,
    shakeProgress: 0,
    sequenceTarget: [],
    sequenceProgress: [],
    isShowingSequence: true,
    activeSequenceNode: null,
    completed: false,
  );

  final MissionType type;
  final int difficulty;
  final String mathQuestion;
  final int mathAnswer;
  final int shakeTarget;
  final int shakeProgress;
  final List<int> sequenceTarget;
  final List<int> sequenceProgress;
  final bool isShowingSequence;
  final int? activeSequenceNode;
  final bool completed;

  MissionState copyWith({
    MissionType? type,
    int? difficulty,
    String? mathQuestion,
    int? mathAnswer,
    int? shakeTarget,
    int? shakeProgress,
    List<int>? sequenceTarget,
    List<int>? sequenceProgress,
    bool? isShowingSequence,
    int? activeSequenceNode,
    bool clearActiveNode = false,
    bool? completed,
  }) {
    return MissionState(
      type: type ?? this.type,
      difficulty: difficulty ?? this.difficulty,
      mathQuestion: mathQuestion ?? this.mathQuestion,
      mathAnswer: mathAnswer ?? this.mathAnswer,
      shakeTarget: shakeTarget ?? this.shakeTarget,
      shakeProgress: shakeProgress ?? this.shakeProgress,
      sequenceTarget: sequenceTarget ?? this.sequenceTarget,
      sequenceProgress: sequenceProgress ?? this.sequenceProgress,
      isShowingSequence: isShowingSequence ?? this.isShowingSequence,
      activeSequenceNode: clearActiveNode ? null : (activeSequenceNode ?? this.activeSequenceNode),
      completed: completed ?? this.completed,
    );
  }
}

final missionControllerProvider =
    StateNotifierProvider<MissionController, MissionState>((ref) {
      return MissionController();
    });

class MissionController extends StateNotifier<MissionState> {
  MissionController() : super(MissionState.initial());

  StreamSubscription<AccelerometerEvent>? _subscription;
  int _lastShakeTime = 0;

  void configure({required MissionType type, required int difficulty}) {
    state = MissionState.initial().copyWith(type: type, difficulty: difficulty);
    if (type == MissionType.math) {
      _generateMath();
    } else if (type == MissionType.shake) {
      _startShake();
    } else {
      _startMemorySequence();
    }
  }

  void _generateMath() {
    final random = Random();
    final upper = 10 + (state.difficulty * 6);
    final a = random.nextInt(upper) + 1;
    final b = random.nextInt(upper) + 1;
    final useMultiply = state.difficulty >= 3 && random.nextBool();
    if (useMultiply) {
      state = state.copyWith(mathQuestion: '$a × $b', mathAnswer: a * b);
      return;
    }
    final useSubtract = random.nextBool();
    if (useSubtract) {
      final high = max(a, b);
      final low = min(a, b);
      state = state.copyWith(
        mathQuestion: '$high - $low',
        mathAnswer: high - low,
      );
      return;
    }
    state = state.copyWith(mathQuestion: '$a + $b', mathAnswer: a + b);
  }

  bool submitMathAnswer(String answer) {
    final parsed = int.tryParse(answer.trim());
    if (parsed == state.mathAnswer) {
      state = state.copyWith(completed: true);
      return true;
    }
    return false;
  }

  void _startShake() {
    _subscription?.cancel();
    final target = 15 + (state.difficulty * 8);
    state = state.copyWith(
      shakeTarget: target,
      shakeProgress: 0,
      completed: false,
    );
    _subscription = accelerometerEventStream().listen((event) {
      final force = (event.x.abs() + event.y.abs() + event.z.abs());
      final now = DateTime.now().millisecondsSinceEpoch;
      if (force > 20 && now - _lastShakeTime > 180) {
        _lastShakeTime = now;
        final next = state.shakeProgress + 1;
        final done = next >= state.shakeTarget;
        state = state.copyWith(shakeProgress: next, completed: done);
      }
    });
  }

  void _startMemorySequence() async {
    final length = 3 + state.difficulty;
    final random = Random();
    final target = List.generate(length, (_) => random.nextInt(4));
    state = state.copyWith(
      sequenceTarget: target,
      sequenceProgress: [],
      isShowingSequence: true,
      completed: false,
      clearActiveNode: true,
    );
    await Future.delayed(const Duration(milliseconds: 500));
    for (int i = 0; i < target.length; i++) {
      if (!mounted) return;
      state = state.copyWith(activeSequenceNode: target[i]);
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      state = state.copyWith(clearActiveNode: true);
      await Future.delayed(const Duration(milliseconds: 200));
    }
    if (!mounted) return;
    state = state.copyWith(isShowingSequence: false);
  }

  bool submitSequenceNode(int node) {
    if (state.isShowingSequence) return false;
    final progress = [...state.sequenceProgress, node];
    final currentIndex = progress.length - 1;
    if (state.sequenceTarget[currentIndex] != node) {
      // Failed, reset
      state = state.copyWith(sequenceProgress: []);
      return false;
    }
    state = state.copyWith(sequenceProgress: progress);
    if (progress.length == state.sequenceTarget.length) {
      state = state.copyWith(completed: true);
      return true;
    }
    return true;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

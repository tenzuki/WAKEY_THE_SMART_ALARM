import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/data/models/mission_type.dart';
import 'package:wakey/features/alarm/alarm_controller.dart';
import 'package:wakey/features/mission/mission_controller.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/features/stats/stats_controller.dart';
import 'package:wakey/ui/screens/success_screen.dart';
import 'package:wakey/ui/widgets/sleep_note_dialog.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class MissionScreen extends ConsumerStatefulWidget {
  const MissionScreen({super.key});
  static const route = '/mission';

  @override
  ConsumerState<MissionScreen> createState() => _MissionScreenState();
}

class _MissionScreenState extends ConsumerState<MissionScreen> {
  final TextEditingController _mathController = TextEditingController();
  String _feedback = '';
  int _attempt = 1;

  // Countdown timer
  late final Stopwatch _stopwatch;
  Timer? _timer;
  int _elapsedSec = 0;

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch()..start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSec = _stopwatch.elapsed.inSeconds);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final alarmState = ref.read(alarmControllerProvider);
      final alarm = alarmState.activeAlarm;
      final session = alarmState.activeSession;
      if (alarm == null || session == null) {
        return;
      }
      final monetization = ref.read(monetizationControllerProvider);
      var type = alarm.missionType;
      final missionLocked = !monetization.hasPremiumAccess &&
          type != MissionType.math;
      if (missionLocked) {
        type = MissionType.math;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Premium trial expired. Switched to Math mission.',
              ),
            ),
          );
        }
      }
      ref
          .read(missionControllerProvider.notifier)
          .configure(type: type, difficulty: alarm.baseDifficulty);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    _mathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mission = ref.watch(missionControllerProvider);
    ref.listen(missionControllerProvider, (_, next) async {
      if (next.completed) {
        await ref.read(alarmControllerProvider.notifier).completeMission();

        // Difficulty progression: nudge baseDifficulty if user is excelling
        final stats = ref.read(statsControllerProvider);
        final alarmState = ref.read(alarmControllerProvider);
        if (stats.respectLevel > 70 && alarmState.activeAlarm != null) {
          final alarm = alarmState.activeAlarm!;
          final newDiff = (alarm.baseDifficulty + 1).clamp(1, 10);
          if (newDiff != alarm.baseDifficulty) {
            await ref
                .read(alarmControllerProvider.notifier)
                .upsertAlarm(alarm.copyWith(baseDifficulty: newDiff));
          }
        }

        if (!context.mounted) return;

        // Show sleep note dialog
        final rating = await showSleepNoteDialog(context);
        if (rating != null && context.mounted) {
          await ref
              .read(statsControllerProvider.notifier)
              .recordSleepRating(rating);
        }

        if (!context.mounted) return;
        Navigator.pushNamedAndRemoveUntil(
          context,
          SuccessScreen.route,
          (route) => route.settings.name == '/',
        );
      }
    });

    final isMath = mission.type == MissionType.math;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: WakeyBackground()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: null,
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.transparent,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            isMath ? 'Math Mission' : 'Shake Mission',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        // Elapsed timer
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.superAngry.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.superAngry.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.timer_rounded,
                                size: 14,
                                color: AppColors.superAngry,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${_elapsedSec ~/ 60}:${(_elapsedSec % 60).toString().padLeft(2, '0')}',
                                style: const TextStyle(
                                  color: AppColors.superAngry,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _DifficultyDots(level: mission.difficulty),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: isMath
                            ? _buildMathMission(context, mission)
                            : mission.type == MissionType.memorySequence
                            ? _buildMemorySequenceMission(context, mission)
                            : _buildShakeMission(context, mission),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMathMission(BuildContext context, MissionState mission) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'x', '0', 'ok'];
    return Column(
      children: [
        Text(
          'Solve to stop the alarm',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 24),
        Text(
          '${mission.mathQuestion} = ?',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            fontSize: 44,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: AppColors.backgroundDeep.withValues(alpha: 0.5),
            border: Border.all(color: AppColors.divider),
          ),
          child: Text(
            _mathController.text.isEmpty
                ? 'Enter answer'
                : _mathController.text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          itemCount: keys.length,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.65,
          ),
          itemBuilder: (context, index) {
            final key = keys[index];
            final isSubmit = key == 'ok';
            return ElevatedButton(
              onPressed: () {
                if (key == 'x') {
                  if (_mathController.text.isNotEmpty) {
                    setState(() {
                      _mathController.text = _mathController.text.substring(
                        0,
                        _mathController.text.length - 1,
                      );
                    });
                  }
                  return;
                }
                if (isSubmit) {
                  final ok = ref
                      .read(missionControllerProvider.notifier)
                      .submitMathAnswer(_mathController.text);
                  setState(() {
                    _feedback = ok ? 'Correct.' : 'Wrong answer. Try again.';
                    if (!ok) {
                      _attempt += 1;
                      _mathController.clear();
                      if (_attempt > 3) {
                        _attempt = 1;
                        _feedback = 'Failed! Harder question generated.';
                        ref
                            .read(missionControllerProvider.notifier)
                            .configure(
                              type: MissionType.math,
                              difficulty: mission.difficulty + 1,
                            );
                      }
                    }
                  });
                  return;
                }
                setState(() => _mathController.text += key);
              },
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: isSubmit
                    ? AppColors.primary
                    : AppColors.surfaceSoft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                isSubmit ? '✓' : key,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Text(
          _feedback.isEmpty ? 'Attempt $_attempt of 3' : _feedback,
          style: TextStyle(
            color: _feedback.startsWith('Wrong')
                ? AppColors.superAngry
                : AppColors.primarySoft,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildShakeMission(BuildContext context, MissionState mission) {
    final progress = (mission.shakeProgress / mission.shakeTarget)
        .clamp(0, 1)
        .toDouble();
    return Column(
      children: [
        const SizedBox(height: 12),
        Text(
          'Shake your phone\n${mission.shakeTarget} times',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: 220,
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: progress,
                strokeWidth: 14,
                color: AppColors.primary,
                backgroundColor: AppColors.surfaceSoft,
              ),
              Text(
                '${mission.shakeProgress}\n/ ${mission.shakeTarget}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Keep shaking!',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildMemorySequenceMission(
    BuildContext context,
    MissionState mission,
  ) {
    final colors = [
      AppColors.primary,
      AppColors.success,
      AppColors.angry,
      AppColors.superAngry,
    ];
    return Column(
      children: [
        const SizedBox(height: 12),
        Text(
          mission.isShowingSequence
              ? 'Memorize the pattern!'
              : 'Repeat the pattern',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 30),
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    final ok = ref
                        .read(missionControllerProvider.notifier)
                        .submitSequenceNode(index);
                    if (ok) {
                      setState(() => _feedback = '');
                    } else if (!mission.isShowingSequence) {
                      setState(() => _feedback = 'Wrong! Watch again.');
                      ref
                          .read(missionControllerProvider.notifier)
                          .configure(
                            type: MissionType.memorySequence,
                            difficulty: mission.difficulty,
                          );
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color:
                          (mission.isShowingSequence &&
                              mission.activeSequenceNode == index)
                          ? Colors.white
                          : (!mission.isShowingSequence &&
                                mission.sequenceProgress.isNotEmpty &&
                                index == mission.sequenceProgress.last)
                          ? Colors.white.withValues(alpha: 0.8)
                          : colors[index],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 2,
                      ),
                      boxShadow:
                          (mission.isShowingSequence &&
                              mission.activeSequenceNode == index)
                          ? [
                              BoxShadow(
                                color: colors[index],
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _feedback,
          style: const TextStyle(
            color: AppColors.superAngry,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _DifficultyDots extends StatelessWidget {
  const _DifficultyDots({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final active = index < (level / 2).ceil().clamp(1, 3);
        return Container(
          width: 46,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: active ? AppColors.primary : AppColors.surfaceSoft,
          ),
        );
      }),
    );
  }
}

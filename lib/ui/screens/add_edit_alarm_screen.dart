import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/core/services/ad_service.dart';
import 'package:wakey/core/services/android_alarm_platform.dart';
import 'package:wakey/data/models/alarm_model.dart';
import 'package:wakey/data/models/mission_type.dart';
import 'package:wakey/features/alarm/alarm_controller.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/ui/screens/premium_screen.dart';
import 'package:wakey/ui/widgets/mission_card.dart';
import 'package:wakey/ui/widgets/primary_button.dart';
import 'package:wakey/ui/widgets/section_header.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class AddEditAlarmScreen extends ConsumerStatefulWidget {
  const AddEditAlarmScreen({super.key});
  static const route = '/alarm-form';

  @override
  ConsumerState<AddEditAlarmScreen> createState() => _AddEditAlarmScreenState();
}

class _AddEditAlarmScreenState extends ConsumerState<AddEditAlarmScreen> {
  late AlarmModel _alarm;
  bool _isInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      _alarm =
          (ModalRoute.of(context)?.settings.arguments as AlarmModel?) ??
          AlarmModel.createDefault();
      _isInit = true;
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _alarm.hour, minute: _alarm.minute),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(alwaysUse24HourFormat: false),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _alarm = _alarm.copyWith(hour: picked.hour, minute: picked.minute);
    });
  }

  Future<void> _selectMission(MissionType type) async {
    final monetization = ref.read(monetizationControllerProvider);
    final notifier = ref.read(monetizationControllerProvider.notifier);
    final locked = !monetization.hasPremiumAccess && type != MissionType.math;

    if (locked) {
      final rewarded = await AdService.showRewardedAd(
        onRewarded: () async {
          await notifier.startRewardedTrial24h();
        },
      );
      if (!rewarded) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ad unavailable. Try again or go Premium.'),
          ),
        );
        return;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Premium features unlocked for 24 hours.'),
        ),
      );
    }
    if (!mounted) return;
    setState(() => _alarm = _alarm.copyWith(missionType: type));
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final time = DateFormat(
      'hh : mm a',
    ).format(DateTime(2026, 1, 1, _alarm.hour, _alarm.minute));
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      ),
                      Expanded(
                        child: Text(
                          'Add Alarm',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          final nextMillis = _computeNextTrigger(_alarm);
                          final diff = DateTime.fromMillisecondsSinceEpoch(
                            nextMillis,
                          ).difference(DateTime.now());
                          final hours = diff.inHours;
                          final minutes = diff.inMinutes % 60;
                          final String timeMsg = hours > 0
                              ? 'Alarm set for $hours hours and $minutes minutes from now.'
                              : 'Alarm set for $minutes minutes from now.';

                          await ref
                              .read(alarmControllerProvider.notifier)
                              .upsertAlarm(_alarm);
                          if (!context.mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(timeMsg)));
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.check, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                    children: [
                      GestureDetector(
                        onTap: _pickTime,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            children: [
                              Text(
                                time,
                                style: Theme.of(context).textTheme.headlineLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 48,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Tap to pick time',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Alarm Label
                      TextField(
                        decoration: InputDecoration(
                          labelText: 'Label (Optional)',
                          hintText: 'e.g. Work, Gym, School',
                          prefixIcon: const Icon(
                            Icons.label_outline_rounded,
                            color: AppColors.textMuted,
                          ),
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.divider,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.divider,
                            ),
                          ),
                        ),
                        controller: TextEditingController(text: _alarm.label)
                          ..selection = TextSelection.fromPosition(
                            TextPosition(offset: _alarm.label.length),
                          ),
                        onChanged: (val) {
                          _alarm = _alarm.copyWith(label: val);
                        },
                      ),
                      const SizedBox(height: 12),
                      // Alarm Message
                      TextField(
                        decoration: InputDecoration(
                          labelText: 'Alarm Message (Optional)',
                          hintText: 'Wake up for gym!',
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.divider,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.divider,
                            ),
                          ),
                        ),
                        controller: TextEditingController(text: _alarm.message)
                          ..selection = TextSelection.fromPosition(
                            TextPosition(offset: _alarm.message.length),
                          ),
                        onChanged: (val) {
                          _alarm = _alarm.copyWith(message: val);
                        },
                      ),
                      const SizedBox(height: 20),
                      const SectionHeader(title: 'Repeat'),
                      const SizedBox(height: 8),
                      Row(
                        children: List.generate(7, (index) {
                          final day = index == 0 ? 7 : index;
                          final selected = _alarm.repeatDays.contains(day);
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(24),
                                onTap: () {
                                  final next = [..._alarm.repeatDays];
                                  selected ? next.remove(day) : next.add(day);
                                  next.sort();
                                  setState(
                                    () => _alarm = _alarm.copyWith(
                                      repeatDays: next,
                                    ),
                                  );
                                },
                                child: Container(
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.surfaceSoft,
                                  ),
                                  child: Center(
                                    child: Text(
                                      labels[index],
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: selected
                                            ? Colors.white
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 20),
                      const SectionHeader(title: 'Mission'),
                      const SizedBox(height: 8),
                      if (!ref
                          .watch(monetizationControllerProvider)
                          .hasPremiumAccess)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Math is free. Shake/Memory are premium. Watch one ad to unlock all premium features for 24h.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      MissionCard(
                        title: 'Math Problems',
                        subtitle: 'Solve equation to stop alarm',
                        icon: Icons.calculate,
                        selected: _alarm.missionType == MissionType.math,
                        onTap: () => _selectMission(MissionType.math),
                      ),
                      const SizedBox(height: 8),
                      MissionCard(
                        title: 'Shake Mission',
                        subtitle:
                            ref
                                .watch(monetizationControllerProvider)
                                .hasPremiumAccess
                            ? 'Shake your phone repeatedly'
                            : 'Premium mission (or watch ad for 24h unlock)',
                        icon: Icons.vibration,
                        selected: _alarm.missionType == MissionType.shake,
                        onTap: () => _selectMission(MissionType.shake),
                      ),
                      const SizedBox(height: 8),
                      MissionCard(
                        title: 'Memory Sequence',
                        subtitle:
                            ref
                                .watch(monetizationControllerProvider)
                                .hasPremiumAccess
                            ? 'Repeat the pattern to dismiss'
                            : 'Premium mission (or watch ad for 24h unlock)',
                        icon: Icons.grid_view_rounded,
                        selected:
                            _alarm.missionType == MissionType.memorySequence,
                        onTap: () => _selectMission(MissionType.memorySequence),
                      ),
                      const SizedBox(height: 20),
                      _SettingRow(
                        title: 'Alarm Tone',
                        value: _alarm.toneUri.contains('level_')
                            ? 'Grandma Level ${_alarm.toneUri.split('_').last}'
                            : 'Grandma Tone',
                        onTap: () async {
                          final selected = await _showTonePicker(
                            context,
                            _alarm.toneUri,
                          );
                          if (selected != null) {
                            setState(() {
                              _alarm = _alarm.copyWith(toneUri: selected);
                            });
                          }
                        },
                      ),
                      _SettingRow(
                        title: 'Mission Difficulty',
                        value: '${_alarm.baseDifficulty}',
                        onTap: () async {
                          final selected = await _pickFromBottomSheet<int>(
                            context,
                            title: 'Difficulty',
                            values: [1, 2, 3, 4, 5],
                            label: (value) => '$value',
                          );
                          if (selected != null) {
                            setState(
                              () => _alarm = _alarm.copyWith(
                                baseDifficulty: selected,
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: PrimaryButton(
          label: 'Save Alarm',
          onPressed: () async {
            final nextMillis = _computeNextTrigger(_alarm);
            final diff = DateTime.fromMillisecondsSinceEpoch(
              nextMillis,
            ).difference(DateTime.now());
            final hours = diff.inHours;
            final minutes = diff.inMinutes % 60;
            final String timeMsg = hours > 0
                ? 'Alarm set for $hours hours and $minutes minutes from now.'
                : 'Alarm set for $minutes minutes from now.';

            await ref
                .read(alarmControllerProvider.notifier)
                .upsertAlarm(_alarm);
            if (!context.mounted) {
              return;
            }
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(timeMsg)));
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  Future<String?> _showTonePicker(BuildContext context, String current) async {
    final monetization = ref.read(monetizationControllerProvider);
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (context) {
        String selected = current;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Select Tone',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      monetization.hasPremiumAccess
                          ? 'Premium active: all tones unlocked'
                          : monetization.isTrialActive
                          ? 'Trial active: all premium features unlocked'
                          : 'Levels 1-5 are free. Watch one ad for 24h premium unlock.',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 300,
                      child: ListView.builder(
                        itemCount: 10,
                        itemBuilder: (context, index) {
                          final level = index + 1;
                          final uri = 'raw/grandma_level_$level';
                          final isLocked =
                              !monetization.hasPremiumAccess && level > 5;
                          final isSelected = selected == uri;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            tileColor: isSelected
                                ? AppColors.primary.withValues(alpha: 0.14)
                                : null,
                            leading: Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            title: Row(
                              children: [
                                Expanded(child: Text('Grandma Level $level')),
                                if (level > 5)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isLocked
                                          ? AppColors.angry.withValues(
                                              alpha: 0.2,
                                            )
                                          : AppColors.primary.withValues(
                                              alpha: 0.22,
                                            ),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      isLocked ? 'PRO LOCK' : 'PRO',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            onTap: () async {
                              final locked = ref
                                  .read(monetizationControllerProvider.notifier)
                                  .isPremiumToneLocked(uri);
                              if (locked) {
                                final rewarded = await AdService.showRewardedAd(
                                  onRewarded: () async {
                                    await ref
                                        .read(
                                          monetizationControllerProvider
                                              .notifier,
                                        )
                                        .startRewardedTrial24h();
                                  },
                                );
                                if (!rewarded) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Ad unavailable. Try again or go Premium.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Premium features unlocked for 24 hours.',
                                    ),
                                  ),
                                );
                              }
                              setSheetState(() => selected = uri);
                              await AndroidAlarmPlatform.previewAlarmAudio(uri);
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!monetization.hasPremiumAccess)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.pushNamed(context, PremiumScreen.route);
                          },
                          child: const Text('Go Premium for all tones'),
                        ),
                      ),
                    PrimaryButton(
                      label: 'Confirm',
                      onPressed: () {
                        AndroidAlarmPlatform.stopPreviewAudio();
                        Navigator.pop(context, selected);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((value) {
      AndroidAlarmPlatform.stopPreviewAudio();
      return value;
    });
  }

  Future<T?> _pickFromBottomSheet<T>(
    BuildContext context, {
    required String title,
    required List<T> values,
    required String Function(T value) label,
  }) async {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ...values.map((item) {
                  return ListTile(
                    title: Text(label(item)),
                    onTap: () => Navigator.pop(context, item),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  int _computeNextTrigger(AlarmModel alarm) {
    final now = DateTime.now();
    final base = DateTime(
      now.year,
      now.month,
      now.day,
      alarm.hour,
      alarm.minute,
    );
    if (alarm.repeatDays.isEmpty) {
      return (base.isAfter(now) ? base : base.add(const Duration(days: 1)))
          .millisecondsSinceEpoch;
    }
    for (var offset = 0; offset < 8; offset++) {
      final candidate = base.add(Duration(days: offset));
      if (alarm.repeatDays.contains(candidate.weekday) &&
          candidate.isAfter(now)) {
        return candidate.millisecondsSinceEpoch;
      }
    }
    return base.add(const Duration(days: 1)).millisecondsSinceEpoch;
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/data/models/alarm_model.dart';
import 'package:wakey/ui/widgets/toggle_switch.dart';
import 'package:wakey/ui/widgets/animated_scale_button.dart';

class AlarmCard extends StatefulWidget {
  const AlarmCard({
    super.key,
    required this.alarm,
    required this.onTap,
    required this.onDelete,
    required this.onToggle,
  });

  final AlarmModel alarm;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;

  @override
  State<AlarmCard> createState() => _AlarmCardState();
}

class _AlarmCardState extends State<AlarmCard> {
  Timer? _timer;
  String _countdown = '';

  @override
  void initState() {
    super.initState();
    _updateCountdown();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _updateCountdown();
    });
  }

  @override
  void didUpdateWidget(AlarmCard old) {
    super.didUpdateWidget(old);
    _updateCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _updateCountdown() {
    final millis = widget.alarm.lastScheduledMillis;
    if (!widget.alarm.isEnabled || millis == null) {
      setState(() => _countdown = '');
      return;
    }
    final diff = DateTime.fromMillisecondsSinceEpoch(millis)
        .difference(DateTime.now());
    if (diff.isNegative) {
      setState(() => _countdown = '');
      return;
    }
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    if (h > 0) {
      setState(() => _countdown = 'Rings in ${h}h ${m}m');
    } else {
      setState(() => _countdown = 'Rings in ${m}m');
    }
  }

  @override
  Widget build(BuildContext context) {
    final alarm = widget.alarm;
    final repeatText = alarm.repeatDays.isEmpty
        ? 'Once'
        : _formatDays(alarm.repeatDays);

    return Dismissible(
      key: ValueKey(alarm.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: AppColors.angry,
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_rounded, color: Colors.white, size: 28),
            SizedBox(height: 4),
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        // Quick haptic before confirm
        return true;
      },
      onDismissed: (_) => widget.onDelete(),
      child: AnimatedScaleButton(
        onPressed: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: alarm.isEnabled
                ? AppColors.surface
                : AppColors.surfaceSoft.withValues(alpha: 0.5),
            border: Border.all(
              color: alarm.isEnabled
                  ? AppColors.divider
                  : AppColors.divider.withValues(alpha: 0.4),
            ),
          ),
          child: Opacity(
            opacity: alarm.isEnabled ? 1.0 : 0.55,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Label (if set)
                  if (alarm.label.isNotEmpty) ...[
                    Text(
                      alarm.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontSize: 12.5,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          alarm.timeLabel,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      ToggleSwitch(
                        value: alarm.isEnabled,
                        onChanged: widget.onToggle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        repeatText,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 14,
                        ),
                      ),
                      if (_countdown.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        const Text(
                          '·',
                          style: TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _countdown,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Pill(
                        icon: Icons.extension,
                        label: alarm.missionType.label,
                      ),
                      _Pill(
                        icon: Icons.music_note,
                        label: alarm.toneUri.contains('level_')
                            ? 'Level ${alarm.toneUri.split('_').last}'
                            : 'Classic',
                      ),
                      _Pill(icon: Icons.vibration, label: 'Vibration'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDays(List<int> days) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days.map((d) => labels[d - 1]).join(', ');
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/ui/screens/premium_screen.dart';

class TrialTimerBadge extends ConsumerWidget {
  const TrialTimerBadge({super.key});

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) {
      return '${h}h ${m.toString().padLeft(2, '0')}m';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monetization = ref.watch(monetizationControllerProvider);

    // Only show badge when a trial is running (not for permanent premium)
    if (!monetization.isTrialActive) return const SizedBox.shrink();

    final remaining = monetization.trialRemaining;
    final isUrgent = remaining.inHours < 1;

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, PremiumScreen.route),
      child: _PulseBadge(isUrgent: isUrgent, label: _fmt(remaining)),
    );
  }
}

class _PulseBadge extends StatefulWidget {
  const _PulseBadge({required this.isUrgent, required this.label});
  final bool isUrgent;
  final String label;

  @override
  State<_PulseBadge> createState() => _PulseBadgeState();
}

class _PulseBadgeState extends State<_PulseBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(
      begin: 1.0,
      end: 1.06,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color =
        widget.isUrgent ? const Color(0xFFFF8C00) : AppColors.primary;
    final bg = widget.isUrgent
        ? const Color(0xFFFF8C00).withValues(alpha: 0.18)
        : AppColors.primary.withValues(alpha: 0.18);

    return ScaleTransition(
      scale: widget.isUrgent ? _scale : const AlwaysStoppedAnimation(1.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer_outlined,
              size: 13,
              color: color,
            ),
            const SizedBox(width: 4),
            Text(
              widget.label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

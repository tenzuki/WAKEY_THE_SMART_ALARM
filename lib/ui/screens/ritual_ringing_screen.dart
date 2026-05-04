import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:wakey/core/services/android_alarm_platform.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/rituals/rituals_controller.dart';
import 'package:wakey/ui/screens/main_shell.dart';
import 'package:wakey/ui/widgets/grandma_character_widget.dart';
import 'package:wakey/ui/widgets/heartbeat_text.dart';
import 'package:wakey/ui/widgets/shake_effect.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

// ---------------------------------------------------------------------------
// Route arguments
// ---------------------------------------------------------------------------
class RitualRingingArgs {
  const RitualRingingArgs({required this.ritualId, required this.triggerAtMillis});
  final String ritualId;
  final int triggerAtMillis;
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------
class RitualRingingScreen extends ConsumerStatefulWidget {
  const RitualRingingScreen({super.key});
  static const route = '/ritual-ringing';

  @override
  ConsumerState<RitualRingingScreen> createState() => _RitualRingingScreenState();
}

class _RitualRingingScreenState extends ConsumerState<RitualRingingScreen>
    with TickerProviderStateMixin {
  // Slider state
  double _dragX = 0;
  bool _completed = false;
  late double _trackWidth;

  // Pulse animation for the thumb glow
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  // Fade-out on completion
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  static const double _thumbSize = 64;
  static const double _completionThreshold = 0.85; // 85% drag = done

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut),
    );

    // Always ensure gentle audio plays on the ritual screen.
    // When triggered directly the foreground service already provides audio;
    // when triggered post-alarm (alarm service already stopped) this fills the gap.
    AndroidAlarmPlatform.previewAlarmAudio('raw/grandma_mild');
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Completion
  // ---------------------------------------------------------------------------
  Future<void> _complete(String ritualId) async {
    if (_completed) return;
    setState(() => _completed = true);
    _pulseCtrl.stop();
    HapticFeedback.heavyImpact();

    // Stop both the foreground service audio (direct ritual) and the
    // preview audio (post-alarm ritual) — one of the two will be a no-op.
    await AndroidAlarmPlatform.stopAlarmService();
    await AndroidAlarmPlatform.stopPreviewAudio();

    // Mark ritual done in Riverpod + Hive
    await ref.read(ritualsControllerProvider.notifier).completeRitual(ritualId);

    // Animate out then navigate home
    await _fadeCtrl.forward();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        MainShell.route,
        (_) => false,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Drag helpers
  // ---------------------------------------------------------------------------
  void _onDragStart(DragStartDetails d) {
    _dragX = 0;
  }

  void _onDragUpdate(DragUpdateDetails d, String ritualId) {
    final max = _trackWidth - _thumbSize - 8;
    final prev = _dragX / max;
    setState(() {
      _dragX = (_dragX + d.delta.dx).clamp(0.0, max);
    });
    final curr = _dragX / max;
    // Haptic tick at 25%, 50%, 75%
    for (final milestone in [0.25, 0.50, 0.75]) {
      if (prev < milestone && curr >= milestone) {
        HapticFeedback.selectionClick();
      }
    }
    if (_dragX / max >= _completionThreshold) {
      _complete(ritualId);
    }
  }

  void _onDragEnd(DragEndDetails d) {
    if (!_completed) {
      setState(() => _dragX = 0);
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)?.settings.arguments as RitualRingingArgs?;

    // Safety: if no args somehow, pop back
    if (args == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      });
      return const Scaffold();
    }

    final ritualId = args.ritualId;

    // Find ritual title
    final rituals = ref.watch(ritualsControllerProvider);
    final ritual = rituals.where((r) => r.id == ritualId).cast<dynamic>().firstWhere(
          (_) => true,
          orElse: () => null,
        );
    final ritualTitle = ritual?.title as String? ?? 'Ritual Time!';

    const accentColor = AppColors.calm;
    const glowColor = Color(0xFF2979FF);

    return PopScope(
      canPop: false,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Scaffold(
          body: Stack(
            children: [
              // Background
              Positioned.fill(
                child: WakeyBackground(
                  topGlow: accentColor.withValues(alpha: 0.30),
                  bottomGlow: glowColor.withValues(alpha: 0.18),
                  gradient: const [
                    Color(0xFF061126),
                    Color(0xFF0A2040),
                    Color(0xFF071631),
                  ],
                ),
              ),

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  child: Column(
                    children: [
                      // ── Header ──────────────────────────────────────
                      Text(
                        'RITUAL TIME!',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primarySoft,
                              letterSpacing: 1.5,
                            ),
                      ),
                      const SizedBox(height: 6),
                      HeartbeatText(
                        DateFormat('h:mm a').format(DateTime.now()),
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              fontSize: 58,
                              fontWeight: FontWeight.w900,
                              color: AppColors.text,
                            ),
                      ),
                      const SizedBox(height: 10),

                      // ── Ritual title bubble ──────────────────────────
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSoft.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
                        ),
                        child: Text(
                          ritualTitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                              ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // ── Calm grandma ────────────────────────────────
                      Expanded(
                        child: Center(
                          child: ShakeEffect(
                            enabled: false,
                            amplitude: 2,
                            child: GrandmaCharacterWidget(
                              state: GrandmaState.calm,
                              height: 320,
                            ),
                          ),
                        ),
                      ),

                      // ── Motivational line ────────────────────────────
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.30),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'You\'ve got this! Slide to complete your ritual 💪',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── Glassmorphic DONE slider ─────────────────────
                      _DoneSlider(
                        ritualId: ritualId,
                        completed: _completed,
                        dragX: _dragX,
                        pulseAnim: _pulseAnim,
                        onDragStart: _onDragStart,
                        onDragUpdate: _onDragUpdate,
                        onDragEnd: _onDragEnd,
                        onWidthKnown: (w) => _trackWidth = w,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Glassmorphic DONE Slider widget
// ---------------------------------------------------------------------------
class _DoneSlider extends StatelessWidget {
  const _DoneSlider({
    required this.ritualId,
    required this.completed,
    required this.dragX,
    required this.pulseAnim,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onWidthKnown,
  });

  final String ritualId;
  final bool completed;
  final double dragX;
  final Animation<double> pulseAnim;
  final void Function(DragStartDetails) onDragStart;
  final void Function(DragUpdateDetails, String) onDragUpdate;
  final void Function(DragEndDetails) onDragEnd;
  final void Function(double) onWidthKnown;

  static const double _thumbSize = 64;
  static const double _trackHeight = 72;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final trackW = constraints.maxWidth;
        // Report width back to parent
        WidgetsBinding.instance.addPostFrameCallback((_) => onWidthKnown(trackW));

        final maxDrag = trackW - _thumbSize - 8;
        final progress = completed ? 1.0 : (dragX / maxDrag).clamp(0.0, 1.0);

        return ClipRRect(
          borderRadius: BorderRadius.circular(36),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: AnimatedBuilder(
              animation: pulseAnim,
              builder: (context, child) {
                final glow = completed ? 1.0 : 0.3 + pulseAnim.value * 0.4;
                return Container(
                  height: _trackHeight,
                  width: trackW,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(36),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35 + pulseAnim.value * 0.25),
                      width: 1.5,
                    ),
                    gradient: LinearGradient(
                      colors: [
                        AppColors.surface.withValues(alpha: 0.55),
                        AppColors.surfaceSoft.withValues(alpha: 0.40),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: glow * 0.35),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // ── Fill bar ────────────────────────────────────
                      AnimatedContainer(
                        duration: completed
                            ? const Duration(milliseconds: 300)
                            : Duration.zero,
                        width: (trackW * progress).clamp(0.0, trackW),
                        height: _trackHeight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(36),
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary.withValues(alpha: 0.30),
                              AppColors.primarySoft.withValues(alpha: 0.18),
                            ],
                          ),
                        ),
                      ),

                      // ── Label ────────────────────────────────────────
                      Center(
                        child: AnimatedOpacity(
                          opacity: completed ? 0.0 : (1.0 - progress * 1.8).clamp(0.0, 1.0),
                          duration: const Duration(milliseconds: 150),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: AppColors.textMuted,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Slide to  DONE',
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textMuted,
                                      letterSpacing: 1.2,
                                    ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: AppColors.textMuted,
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ── Completed checkmark ──────────────────────────
                      if (completed)
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_circle_rounded,
                                  color: AppColors.success, size: 28),
                              const SizedBox(width: 8),
                              Text(
                                'DONE!',
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.success,
                                      letterSpacing: 2,
                                    ),
                              ),
                            ],
                          ),
                        ),

                      // ── Draggable thumb ──────────────────────────────
                      if (!completed)
                        Positioned(
                          left: 4 + dragX,
                          child: GestureDetector(
                            onHorizontalDragStart: onDragStart,
                            onHorizontalDragUpdate: (d) => onDragUpdate(d, ritualId),
                            onHorizontalDragEnd: onDragEnd,
                            child: AnimatedBuilder(
                              animation: pulseAnim,
                              builder: (context, _) {
                                return Container(
                                  width: _thumbSize,
                                  height: _thumbSize,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppColors.primary,
                                        AppColors.primarySoft,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.5 + pulseAnim.value * 0.4,
                                        ),
                                        blurRadius: 18 + pulseAnim.value * 14,
                                        spreadRadius: 2 + pulseAnim.value * 4,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

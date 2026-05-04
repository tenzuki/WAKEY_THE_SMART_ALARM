import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/core/utils/wake_quotes.dart';
import 'package:wakey/data/models/ritual_model.dart';
import 'package:wakey/features/rituals/rituals_controller.dart';
import 'package:wakey/features/stats/stats_controller.dart';
import 'package:wakey/ui/screens/main_shell.dart';
import 'package:wakey/ui/screens/ritual_ringing_screen.dart';
import 'package:wakey/ui/widgets/grandma_character_widget.dart';
import 'package:wakey/ui/widgets/primary_button.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class SuccessScreen extends ConsumerStatefulWidget {
  const SuccessScreen({super.key});
  static const route = '/success';

  @override
  ConsumerState<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends ConsumerState<SuccessScreen>
    with SingleTickerProviderStateMixin {
  late ConfettiController _confetti;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 4));
    _confetti.play();

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _confetti.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  /// Returns the first ritual that was due within the last 2 hours and isn't
  /// done yet. This is called after every alarm success so we can immediately
  /// chain into the ritual flow without any native-side coordination.
  RitualModel? _findDueRitual(List<RitualModel> rituals) {
    final now = DateTime.now();
    for (final ritual in rituals) {
      // Don't skip done rituals — if an alarm fires at ritual time, always
      // prompt the ritual so the user can confirm/complete it each alarm session.
      try {
        final dt = DateFormat('hh : mm a').parse(ritual.time);
        final ritualTime =
            DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
        final diffMinutes = now.difference(ritualTime).inMinutes;
        // Due any time in the last 2 hours (covers time spent completing alarm)
        if (diffMinutes >= 0 && diffMinutes <= 120) {
          return ritual;
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(statsControllerProvider);
    final quote = dailyQuote();

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: WakeyBackground(
              topGlow: AppColors.success.withValues(alpha: 0.4),
            ),
          ),

          // ── Confetti from top center ──────────────────────────────
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirection: pi / 2,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 40,
              gravity: 0.25,
              emissionFrequency: 0.05,
              colors: const [
                AppColors.primary,
                AppColors.success,
                AppColors.angry,
                Colors.white,
                Color(0xFFFFD700),
              ],
              shouldLoop: false,
            ),
          ),

          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                child: Column(
                  children: [
                    Text(
                      'Good job!',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'You woke up like a champ!',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.success.withValues(alpha: 0.9),
                      ),
                    ),

                    // ── Streak badge ───────────────────────────────────
                    if (stats.streakDays >= 3) ...[
                      const SizedBox(height: 10),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.6, end: 1.0),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.elasticOut,
                        builder: (context, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF6B00), Color(0xFFFFD700)],
                            ),
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF6B00).withValues(alpha: 0.4),
                                blurRadius: 16,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                '🔥',
                                style: TextStyle(fontSize: 20),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${stats.streakDays} day streak!',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 10),
                    const GrandmaCharacterWidget(
                      state: GrandmaState.calm,
                      height: 220,
                    ),
                    const SizedBox(height: 12),

                    // ── Stats card ─────────────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.shield_rounded,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Respect Level',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          Text(
                            '${stats.respectLevel}',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ],
                      ),
                    ),

                    // ── Motivational quote ─────────────────────────────
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        quote,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: AppColors.textMuted,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ),

                    const Spacer(),
                    PrimaryButton(
                      label: 'Done',
                      onPressed: () {
                        // After every alarm success, check Hive (via Riverpod) for any
                        // ritual that is due "around now" but not yet completed.
                        // This is pure Flutter — no SharedPreferences, no race conditions.
                        final allRituals = ref.read(ritualsControllerProvider);
                        final pendingRitual = _findDueRitual(allRituals);

                        if (pendingRitual != null && mounted) {
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            RitualRingingScreen.route,
                            (_) => false,
                            arguments: RitualRingingArgs(
                              ritualId: pendingRitual.id,
                              triggerAtMillis:
                                  DateTime.now().millisecondsSinceEpoch,
                            ),
                          );
                        } else {
                          if (mounted) {
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              MainShell.route,
                              (_) => false,
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

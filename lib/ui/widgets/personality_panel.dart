import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/data/models/personality_state.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class PersonalityPanel extends StatelessWidget {
  const PersonalityPanel({
    super.key,
    required this.state,
    required this.dialogue,
    this.height = 240,
  });

  final PersonalityState state;
  final String dialogue;
  final double height;

  @override
  Widget build(BuildContext context) {
    final top = switch (state) {
      PersonalityState.calm => AppColors.primary,
      PersonalityState.angry => AppColors.angry,
      PersonalityState.superAngry => AppColors.superAngry,
    };
    final bottom = switch (state) {
      PersonalityState.calm => const Color(0xFF0A2243),
      PersonalityState.angry => const Color(0xFF3A1805),
      PersonalityState.superAngry => const Color(0xFF340A09),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: WakeyBackground(
                topGlow: top.withValues(alpha: 0.44),
                bottomGlow: bottom.withValues(alpha: 0.6),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: top,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    state == PersonalityState.calm
                        ? 'CALM'
                        : state == PersonalityState.angry
                        ? 'ANGRY'
                        : 'SUPER ANGRY',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Image.asset(
                  state.assetPath,
                  height: height,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 8),
                Text(
                  dialogue,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

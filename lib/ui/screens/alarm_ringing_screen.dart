import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/data/models/personality_state.dart';
import 'package:wakey/features/alarm/alarm_controller.dart';
import 'package:wakey/ui/screens/mission_screen.dart';
import 'package:wakey/ui/widgets/grandma_character_widget.dart';
import 'package:wakey/ui/widgets/primary_button.dart';
import 'package:wakey/ui/widgets/shake_effect.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';
import 'package:wakey/ui/widgets/heartbeat_text.dart';

class AlarmRingingScreen extends ConsumerWidget {
  const AlarmRingingScreen({super.key});
  static const route = '/ringing';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(alarmControllerProvider);
    final session = state.activeSession;
    final alarm = state.activeAlarm;
    if (session == null || alarm == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      });
      return const Scaffold();
    }

    // Wakey is strict: Always Super Angry immediately!
    final tone = PersonalityState.superAngry;
    final grandmaState = GrandmaState.superAngry;
    final accent = AppColors.superAngry;
    final dialogue = 'Time to get up! No snoozing allowed. Move now!';


    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: WakeyBackground(
                topGlow: accent.withValues(alpha: 0.4),
                bottomGlow: accent.withValues(alpha: 0.25),
                gradient: [
                  const Color(0xFF061126),
                  tone == PersonalityState.calm
                      ? AppColors.background
                      : const Color(0xFF2A0606),
                  const Color(0xFF120A1D),
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: Column(
                  children: [
                  Text(
                    'WAKEY! WAKEY!',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tone == PersonalityState.calm
                          ? AppColors.angry
                          : AppColors.superAngry,
                    ),
                  ),
                  const SizedBox(height: 6),
                  HeartbeatText(
                    DateFormat('h:mm a').format(DateTime.now()),
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontSize: 58,
                      fontWeight: FontWeight.w900,
                      color: tone == PersonalityState.calm
                          ? AppColors.text
                          : AppColors.superAngry,
                    ),
                  ),
                  if (alarm.message.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: accent.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        alarm.message,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Expanded(
                    child: Center(
                      child: ShakeEffect(
                        enabled: true,
                        amplitude: tone == PersonalityState.calm ? 2 : 7,
                        child: GrandmaCharacterWidget(
                          state: grandmaState,
                          height: 340,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      dialogue,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Start Mission',
                    onPressed: () =>
                        Navigator.pushNamed(context, MissionScreen.route),
                    color: tone == PersonalityState.calm
                        ? AppColors.superAngry
                        : AppColors.superAngry,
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
}

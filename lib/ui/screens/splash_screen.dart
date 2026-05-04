import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/alarm/alarm_controller.dart';
import 'package:wakey/ui/screens/alarm_ringing_screen.dart';
import 'package:wakey/ui/screens/main_shell.dart';
import 'package:wakey/ui/screens/onboarding_screen.dart';
import 'package:wakey/ui/widgets/fade_in_up.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  static const route = '/';

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1200), () async {
      if (!mounted) return;
      final alarmState = ref.read(alarmControllerProvider);

      // Active alarm overrides everything
      if (alarmState.activeSession != null) {
        Navigator.of(context).pushReplacementNamed(AlarmRingingScreen.route);
        return;
      }

      // Onboarding gate — first launch only
      final onboardingDone = await OnboardingScreen.isDone();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        onboardingDone ? MainShell.route : OnboardingScreen.route,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          const SizedBox.expand(
            child: ColoredBox(color: Colors.black),
          ),
          const Positioned.fill(
            child: WakeyBackground(
              backgroundOpacity: 0.22,
              backgroundAlignment: Alignment(0, -0.45),
              backgroundScale: 1.08,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
              child: Column(
                children: [
                  const Spacer(),
                  Align(
                    alignment: Alignment.center,
                    child: FadeInUp(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 132,
                            height: 132,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(34),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF3CB4FF), AppColors.primary],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.5),
                                  blurRadius: 40,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(32),
                              child: Image.asset(
                                'assets/reference/logo.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Wakey',
                            style: Theme.of(context).textTheme.headlineLarge
                                ?.copyWith(fontSize: 52, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Wake up. Or else!',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppColors.primarySoft,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Align(
                    alignment: Alignment.center,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                'assets/reference/ankreon_technologies_logo.png',
                                width: 30,
                                height: 30,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                'Owned by Ankreon Technologies',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

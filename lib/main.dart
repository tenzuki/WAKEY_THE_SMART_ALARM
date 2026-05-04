import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:wakey/core/services/ad_service.dart';
import 'package:wakey/core/services/billing_service.dart';
import 'package:wakey/core/services/android_alarm_platform.dart';
import 'package:wakey/core/utils/app_theme.dart';
import 'package:wakey/data/local/hive_storage.dart';
import 'package:wakey/features/alarm/alarm_controller.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/ui/screens/add_edit_alarm_screen.dart';
import 'package:wakey/ui/screens/alarm_ringing_screen.dart';
import 'package:wakey/ui/screens/add_edit_ritual_screen.dart';
import 'package:wakey/ui/screens/home_screen.dart';
import 'package:wakey/ui/screens/main_shell.dart';
import 'package:wakey/ui/screens/mission_screen.dart';
import 'package:wakey/ui/screens/onboarding_screen.dart';
import 'package:wakey/ui/screens/premium_screen.dart';
import 'package:wakey/ui/screens/ritual_ringing_screen.dart';
import 'package:wakey/ui/screens/rituals_screen.dart';
import 'package:wakey/ui/screens/settings_screen.dart';
import 'package:wakey/ui/screens/splash_screen.dart';
import 'package:wakey/ui/screens/stats_screen.dart';
import 'package:wakey/ui/screens/success_screen.dart';
import 'package:wakey/ui/screens/settings/alarm_settings_screen.dart';
import 'package:wakey/ui/screens/settings/mission_settings_screen.dart';
import 'package:wakey/ui/screens/settings/sound_vibration_screen.dart';
import 'package:wakey/ui/screens/settings/about_screen.dart';
import 'package:wakey/ui/screens/settings/backup_restore_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await HiveStorage.ensureInitialized();
  await AdService.initialize();
  runApp(const ProviderScope(child: WakeyApp()));
}

class WakeyApp extends ConsumerStatefulWidget {
  const WakeyApp({super.key});

  @override
  ConsumerState<WakeyApp> createState() => _WakeyAppState();
}

class _WakeyAppState extends ConsumerState<WakeyApp> {
  @override
  void dispose() {
    BillingService.dispose();
    super.dispose();
  }

  /// Navigator key so we can push RitualRingingScreen from outside the widget tree.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    AndroidAlarmPlatform.initializeListeners(
      onAlarmTriggered: (alarmId, triggerAtMillis) {
        ref
            .read(alarmControllerProvider.notifier)
            .startAlarmSession(
              alarmId: alarmId,
              triggerAtMillis: triggerAtMillis,
            );
      },
      onRitualTriggered: (ritualId, triggerAtMillis) {
        _navigatorKey.currentState?.pushNamed(
          RitualRingingScreen.route,
          arguments: RitualRingingArgs(
            ritualId: ritualId,
            triggerAtMillis: triggerAtMillis,
          ),
        );
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(monetizationControllerProvider.notifier).reload();
      // Initialize Play Billing and restore previous purchases
      await BillingService.initialize(ref);
      await ref.read(alarmControllerProvider.notifier).bootstrap();
      // Cold-start: app was launched by a ritual alarm
      final initialRitual =
          await AndroidAlarmPlatform.getInitialRitualTrigger();
      if (initialRitual != null) {
        await AndroidAlarmPlatform.clearInitialRitualTrigger();
        _navigatorKey.currentState?.pushNamed(
          RitualRingingScreen.route,
          arguments: RitualRingingArgs(
            ritualId: initialRitual['ritualId'] as String,
            triggerAtMillis: initialRitual['triggerAtMillis'] as int,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Wakey',
      theme: buildWakeyTheme(),
      navigatorKey: _navigatorKey,
      initialRoute: SplashScreen.route,
      routes: {
        SplashScreen.route: (_) => const SplashScreen(),
        MainShell.route: (_) => const MainShell(),
        HomeScreen.route: (_) => const HomeScreen(),
        AddEditAlarmScreen.route: (_) => const AddEditAlarmScreen(),
        AddEditRitualScreen.route: (_) => const AddEditRitualScreen(),
        AlarmRingingScreen.route: (_) => const AlarmRingingScreen(),
        MissionScreen.route: (_) => const MissionScreen(),
        OnboardingScreen.route: (_) => const OnboardingScreen(),
        PremiumScreen.route: (_) => const PremiumScreen(),
        SuccessScreen.route: (_) => const SuccessScreen(),
        StatsScreen.route: (_) => const StatsScreen(),
        RitualsScreen.route: (_) => const RitualsScreen(),
        RitualRingingScreen.route: (_) => const RitualRingingScreen(),
        SettingsScreen.route: (_) => const SettingsScreen(),
        AlarmSettingsScreen.route: (_) => const AlarmSettingsScreen(),
        MissionSettingsScreen.route: (_) => const MissionSettingsScreen(),
        SoundVibrationScreen.route: (_) => const SoundVibrationScreen(),
        AboutScreen.route: (_) => const AboutScreen(),
        BackupRestoreScreen.route: (_) => const BackupRestoreScreen(),
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:wakey/core/services/android_alarm_platform.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/ui/screens/premium_screen.dart';
import 'package:wakey/ui/widgets/ad_banner_slot.dart';
import 'package:wakey/ui/widgets/toggle_switch.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';
import 'package:wakey/ui/screens/settings/alarm_settings_screen.dart';
import 'package:wakey/ui/screens/settings/mission_settings_screen.dart';
import 'package:wakey/ui/screens/settings/sound_vibration_screen.dart';
import 'package:wakey/ui/screens/settings/about_screen.dart';
import 'package:wakey/ui/screens/settings/backup_restore_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/features/settings/settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  static const route = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final monetization = ref.watch(monetizationControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
              child: Column(
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/reference/header_logo.png',
                        height: 28,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Settings',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      children: [
                        _ActionRow(
                          title: 'Alarm Settings',
                          onTap: () => Navigator.pushNamed(
                            context,
                            AlarmSettingsScreen.route,
                          ),
                        ),
                        _ActionRow(
                          title: 'Mission Settings',
                          onTap: () => Navigator.pushNamed(
                            context,
                            MissionSettingsScreen.route,
                          ),
                        ),
                        _ActionRow(
                          title: 'Wakey Premium',
                          trailingText: monetization.premiumEnabled
                              ? 'Active'
                              : 'View',
                          onTap: () =>
                              Navigator.pushNamed(context, PremiumScreen.route),
                        ),
                        _ActionRow(
                          title: 'Sound & Vibration',
                          onTap: () => Navigator.pushNamed(
                            context,
                            SoundVibrationScreen.route,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _SwitchRow(
                          title: 'Notifications',
                          value: settings.notificationsEnabled,
                          onChanged: (v) => notifier.toggleNotifications(v),
                        ),
                        _SwitchRow(
                          title: 'Anti-Cheat / Strict Mode',
                          value: settings.strictMode,
                          onChanged: (v) => notifier.toggleStrictMode(v),
                        ),
                        const SizedBox(height: 10),
                        _ActionRow(
                          title: 'Exact Alarm Permission',
                          trailingText: 'Enable',
                          onTap: () async {
                            final granted =
                                await AndroidAlarmPlatform.requestExactAlarmPermission();
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  granted
                                      ? 'Permission is enabled.'
                                      : 'Please allow exact alarm access.',
                                ),
                              ),
                            );
                          },
                        ),
                        _ActionRow(
                          title: 'Notification Permission',
                          trailingText: 'Enable',
                          onTap: () async {
                            final granted =
                                await AndroidAlarmPlatform.requestNotificationPermission();
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  granted
                                      ? 'Notification permission is enabled.'
                                      : 'Allow notifications to show alarm popups.',
                                ),
                              ),
                            );
                          },
                        ),
                        _ActionRow(
                          title: 'Battery Optimization',
                          trailingText: 'Allow Background',
                          onTap: () async {
                            await AndroidAlarmPlatform.openBatteryOptimizationSettings();
                          },
                        ),
                        _ActionRow(
                          title: 'Full-Screen Alarm Popups',
                          trailingText: 'Enable',
                          onTap: () async {
                            await AndroidAlarmPlatform.openFullScreenIntentSettings();
                          },
                        ),
                        _ActionRow(
                          title: 'Alarm Reliability Check',
                          trailingText: 'Run',
                          onTap: () async {
                            final status =
                                await AndroidAlarmPlatform.getAlarmReliabilityStatus();
                            if (!context.mounted) {
                              return;
                            }
                            final exact = status['exactAlarmEnabled'] == true;
                            final battery =
                                status['batteryOptimizationIgnored'] == true;
                            final notifications =
                                status['notificationsEnabled'] == true;
                            final fullScreen =
                                status['fullScreenIntentEnabled'] == true;
                            final allGood =
                                exact && battery && notifications && fullScreen;
                            final msg = allGood
                                ? 'All reliability settings are enabled.'
                                : 'Missing:'
                                      '${exact ? '' : ' Exact Alarm'}'
                                      '${battery ? '' : ' Battery Optimization'}'
                                      '${notifications ? '' : ' Notifications'}'
                                      '${fullScreen ? '' : ' Full-Screen Popup'}';
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(msg.trim())));
                          },
                        ),
                        _ActionRow(
                          title: 'Backup & Restore',
                          onTap: () => Navigator.pushNamed(
                            context,
                            BackupRestoreScreen.route,
                          ),
                        ),
                        _ActionRow(
                          title: 'About Wakey',
                          onTap: () =>
                              Navigator.pushNamed(context, AboutScreen.route),
                        ),
                        if (!monetization.adsRemoved)
                          const AdBannerSlot(compact: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const SizedBox.shrink(),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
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
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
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
          ToggleSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

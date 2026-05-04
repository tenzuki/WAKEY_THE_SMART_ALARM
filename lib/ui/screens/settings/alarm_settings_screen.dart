import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/services/ad_service.dart';
import 'package:wakey/core/services/android_alarm_platform.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/features/settings/settings_controller.dart';
import 'package:wakey/ui/screens/premium_screen.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class AlarmSettingsScreen extends ConsumerStatefulWidget {
  const AlarmSettingsScreen({super.key});
  static const route = '/settings/alarm';

  @override
  ConsumerState<AlarmSettingsScreen> createState() =>
      _AlarmSettingsScreenState();
}

class _AlarmSettingsScreenState extends ConsumerState<AlarmSettingsScreen> {
  /// Stop any running preview when the user leaves this screen.
  @override
  void dispose() {
    AndroidAlarmPlatform.stopPreviewAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final monetization = ref.watch(monetizationControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      extendBody: true,
      appBar: AppBar(title: const Text('Alarm Settings')),
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              const Text(
                'Default Tone',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
              const SizedBox(height: 12),
              if (!monetization.hasPremiumAccess)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Levels 1-5 are free. Watch one ad to unlock premium features for 24h.',
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ...List.generate(10, (index) {
                final level = index + 1;
                return _buildToneOption(
                  context,
                  settings.defaultTone,
                  'raw/grandma_level_$level',
                  'Grandma Level $level',
                  notifier,
                  monetization,
                );
              }),
              if (!monetization.hasPremiumAccess)
                TextButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, PremiumScreen.route),
                  child: const Text('Go Premium for all tones'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToneOption(
    BuildContext context,
    String current,
    String value,
    String label,
    SettingsController notifier,
    MonetizationState monetization,
  ) {
    final isSelected = current == value;
    final levelMatch = RegExp(r'grandma_level_(\d+)').firstMatch(value);
    final level = int.tryParse(levelMatch?.group(1) ?? '1') ?? 1;
    final isLocked = !monetization.hasPremiumAccess && level > 5;
    return InkWell(
      onTap: () async {
        if (isLocked) {
          final rewarded = await AdService.showRewardedAd(
            onRewarded: () async {
              await ref
                  .read(monetizationControllerProvider.notifier)
                  .startRewardedTrial24h();
            },
          );
          if (!rewarded) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ad unavailable. Try again or go Premium.'),
              ),
            );
            return;
          }
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Premium features unlocked for 24 hours.'),
            ),
          );
        }
        notifier.setDefaultTone(value);
        AndroidAlarmPlatform.previewAlarmAudio(value);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (level > 5)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isLocked
                            ? AppColors.angry.withValues(alpha: 0.2)
                            : AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        isLocked ? 'PRO LOCK' : 'PRO',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (isSelected)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.check_circle, color: AppColors.primary),
              ),
            if (!isSelected && isLocked)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.lock_rounded, color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}

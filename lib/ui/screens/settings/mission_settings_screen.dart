import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/services/ad_service.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/data/models/mission_type.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/features/settings/settings_controller.dart';
import 'package:wakey/ui/screens/premium_screen.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class MissionSettingsScreen extends ConsumerWidget {
  const MissionSettingsScreen({super.key});
  static const route = '/settings/mission';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final monetization = ref.watch(monetizationControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Mission Settings')),
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Default Mission',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
              const SizedBox(height: 12),
              if (!monetization.hasPremiumAccess)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Math is free. Shake/Memory need Premium or a 24h rewarded unlock.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              _buildOption(
                context,
                settings.defaultMissionType,
                'math',
                'Math Problems',
                (v) => notifier.setDefaultMissionType(v),
              ),
              _buildOption(
                context,
                settings.defaultMissionType,
                'shake',
                monetization.hasPremiumAccess
                    ? 'Shake Mission'
                    : 'Shake Mission (PRO)',
                (v) => _selectMissionType(context, ref, MissionType.shake, () {
                  notifier.setDefaultMissionType(v);
                }),
              ),
              _buildOption(
                context,
                settings.defaultMissionType,
                'memorySequence',
                monetization.hasPremiumAccess
                    ? 'Memory Sequence'
                    : 'Memory Sequence (PRO)',
                (v) => _selectMissionType(
                  context,
                  ref,
                  MissionType.memorySequence,
                  () {
                    notifier.setDefaultMissionType(v);
                  },
                ),
              ),
              if (!monetization.hasPremiumAccess)
                TextButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, PremiumScreen.route),
                  child: const Text('Go Premium'),
                ),
              const SizedBox(height: 24),
              const Text(
                'Default Difficulty',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
              const SizedBox(height: 12),
              _buildOption(
                context,
                settings.defaultDifficulty,
                1,
                'Easy (1)',
                (v) => notifier.setDefaultDifficulty(v),
              ),
              _buildOption(
                context,
                settings.defaultDifficulty,
                2,
                'Medium (2)',
                (v) => notifier.setDefaultDifficulty(v),
              ),
              _buildOption(
                context,
                settings.defaultDifficulty,
                3,
                'Hard (3)',
                (v) => notifier.setDefaultDifficulty(v),
              ),
              _buildOption(
                context,
                settings.defaultDifficulty,
                4,
                'Expert (4)',
                (v) => notifier.setDefaultDifficulty(v),
              ),
              _buildOption(
                context,
                settings.defaultDifficulty,
                5,
                'Insane (5)',
                (v) => notifier.setDefaultDifficulty(v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _selectMissionType(
    BuildContext context,
    WidgetRef ref,
    MissionType type,
    VoidCallback onAllowed,
  ) async {
    final monetization = ref.read(monetizationControllerProvider);
    final notifier = ref.read(monetizationControllerProvider.notifier);
    final locked = !monetization.hasPremiumAccess && type != MissionType.math;
    if (locked) {
      final rewarded = await AdService.showRewardedAd(
        onRewarded: () async {
          await notifier.startRewardedTrial24h();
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
    onAllowed();
  }

  Widget _buildOption<T>(
    BuildContext context,
    T current,
    T value,
    String label,
    ValueChanged<T> onSelect,
  ) {
    final isSelected = current == value;
    return InkWell(
      onTap: () => onSelect(value),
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
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/settings/settings_controller.dart';
import 'package:wakey/ui/widgets/toggle_switch.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class SoundVibrationScreen extends ConsumerWidget {
  const SoundVibrationScreen({super.key});
  static const route = '/settings/sound-vibration';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Sound & Vibration')),
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
            Container(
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
                      'Vibrate on Alarm',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  ToggleSwitch(
                    value: settings.vibrationEnabled,
                    onChanged: (v) => notifier.toggleVibration(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Wakey automatically sets system alarm volume to max to ensure you wake up.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            ],
          ),
        ],
      ),
    );
  }
}

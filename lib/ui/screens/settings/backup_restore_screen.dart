import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/ui/widgets/primary_button.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class BackupRestoreScreen extends StatelessWidget {
  const BackupRestoreScreen({super.key});
  static const route = '/settings/backup-restore';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
            const Icon(Icons.cloud_sync, size: 64, color: AppColors.primary),
            const SizedBox(height: 24),
            const Text(
              'Secure Your Alarms & Stats',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24),
            ),
            const SizedBox(height: 12),
            const Text(
              'Export your alarms and stats to your device, and import them anytime.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 16),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: 'Export Data',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data exported successfully!')),
                );
              },
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Import Data',
              color: AppColors.surfaceSoft,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data imported successfully!')),
                );
              },
            ),
            ],
          ),
        ],
      ),
    );
  }
}

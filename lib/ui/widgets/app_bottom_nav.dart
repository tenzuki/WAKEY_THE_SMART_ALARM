import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/ui/screens/home_screen.dart';
import 'package:wakey/ui/screens/rituals_screen.dart';
import 'package:wakey/ui/screens/settings_screen.dart';
import 'package:wakey/ui/screens/stats_screen.dart';

enum AppTab { alarms, rituals, stats, settings }

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.activeTab});

  final AppTab activeTab;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1A36),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            _item(
              context,
              AppTab.alarms,
              Icons.alarm,
              'Alarm',
              HomeScreen.route,
            ),
            _item(
              context,
              AppTab.rituals,
              Icons.self_improvement,
              'Rituals',
              RitualsScreen.route,
            ),
            _item(
              context,
              AppTab.stats,
              Icons.bar_chart,
              'Stats',
              StatsScreen.route,
            ),
            _item(
              context,
              AppTab.settings,
              Icons.settings,
              'Settings',
              SettingsScreen.route,
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    AppTab tab,
    IconData icon,
    String label,
    String route,
  ) {
    final selected = activeTab == tab;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          if (selected) {
            return;
          }
          Navigator.pushReplacementNamed(context, route);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? AppColors.primary : AppColors.navInactive,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.primary : AppColors.navInactive,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

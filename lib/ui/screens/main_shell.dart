import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/ui/screens/add_edit_alarm_screen.dart';
import 'package:wakey/ui/screens/add_edit_ritual_screen.dart';
import 'package:wakey/ui/screens/home_screen.dart';
import 'package:wakey/ui/screens/rituals_screen.dart';
import 'package:wakey/ui/screens/settings_screen.dart';
import 'package:wakey/ui/screens/stats_screen.dart';
import 'package:wakey/ui/widgets/trial_expiry_dialog.dart';
import 'package:wakey/ui/widgets/trial_timer_badge.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});
  static const route = '/shell';

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with TickerProviderStateMixin {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _trialWasActive = false;
  bool _expiryDialogShown = false;

  static const _tabs = [
    _TabMeta(icon: Icons.alarm_rounded, label: 'Alarm'),
    _TabMeta(icon: Icons.self_improvement, label: 'Rituals'),
    _TabMeta(icon: Icons.bar_chart_rounded, label: 'Stats'),
    _TabMeta(icon: Icons.settings_rounded, label: 'Settings'),
  ];

  static const _pages = [
    HomeScreen(),
    RitualsScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Seed initial trial state so we can detect the active→expired edge
      final m = ref.read(monetizationControllerProvider);
      _trialWasActive = m.isTrialActive;
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _jumpToTab(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _onCenterAddPressed() async {
    if (_currentIndex == 0) {
      await Navigator.pushNamed(context, AddEditAlarmScreen.route);
      return;
    }
    if (_currentIndex == 1) {
      await Navigator.pushNamed(context, AddEditRitualScreen.route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final addEnabled = _currentIndex == 0 || _currentIndex == 1;

    // Detect trial active→expired transition and show dialog once
    final monetization = ref.watch(monetizationControllerProvider);
    if (_trialWasActive && !monetization.isTrialActive && !_expiryDialogShown) {
      _expiryDialogShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showTrialExpiredDialog(context, ref).then((_) {
            _expiryDialogShown = false;
          });
        }
      });
    }
    _trialWasActive = monetization.isTrialActive;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          PageView(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (i) {
              HapticFeedback.selectionClick();
              setState(() => _currentIndex = i);
            },
            children: _pages,
          ),
          // Trial countdown badge — top-right corner
          const Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.only(top: 8, right: 12),
                child: TrialTimerBadge(),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _AnimatedBottomNav(
        tabs: _tabs,
        currentIndex: _currentIndex,
        onTabSelected: _jumpToTab,
        onCenterAddPressed: _onCenterAddPressed,
        centerAddEnabled: addEnabled,
      ),
    );
  }
}

class _TabMeta {
  const _TabMeta({required this.icon, required this.label});
  final IconData icon;
  final String label;
}

class _AnimatedBottomNav extends StatefulWidget {
  const _AnimatedBottomNav({
    required this.tabs,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onCenterAddPressed,
    required this.centerAddEnabled,
  });

  final List<_TabMeta> tabs;
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onCenterAddPressed;
  final bool centerAddEnabled;

  @override
  State<_AnimatedBottomNav> createState() => _AnimatedBottomNavState();
}

class _AnimatedBottomNavState extends State<_AnimatedBottomNav>
    with SingleTickerProviderStateMixin {
  static const _centerGap = 80.0;

  late AnimationController _bounceCtrl;
  late Animation<double> _bounceAnim;
  int _lastTapped = 0;

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _bounceAnim = Tween<double>(
      begin: 1.0,
      end: 1.25,
    ).animate(CurvedAnimation(parent: _bounceCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _tap(int index) {
    _lastTapped = index;
    _bounceCtrl.forward().then((_) => _bounceCtrl.reverse());
    widget.onTabSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        height: 74,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF07172E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.12),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final navWidth = constraints.maxWidth - _centerGap;
            final itemW = navWidth / 4;
            final indicatorLeft = widget.currentIndex <= 1
                ? 6 + (widget.currentIndex * itemW)
                : 6 +
                      (2 * itemW) +
                      _centerGap +
                      ((widget.currentIndex - 2) * itemW);

            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOutCubic,
                  left: indicatorLeft,
                  top: 0,
                  bottom: 0,
                  width: itemW - 12,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1554CC), AppColors.primary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.40),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: _tabItem(0)),
                    Expanded(child: _tabItem(1)),
                    const SizedBox(width: _centerGap),
                    Expanded(child: _tabItem(2)),
                    Expanded(child: _tabItem(3)),
                  ],
                ),
                Align(
                  alignment: Alignment.center,
                  child: GestureDetector(
                    onTap: widget.centerAddEnabled
                        ? widget.onCenterAddPressed
                        : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.centerAddEnabled
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.35),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.28),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 30,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tabItem(int index) {
    final selected = index == widget.currentIndex;
    final tapped = index == _lastTapped;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(index),
      child: AnimatedBuilder(
        animation: _bounceAnim,
        builder: (context, child) {
          final scale = (tapped && _bounceCtrl.isAnimating)
              ? _bounceAnim.value
              : 1.0;
          return Transform.scale(scale: scale, child: child);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                widget.tabs[index].icon,
                key: ValueKey(selected),
                size: selected ? 22 : 20,
                color: selected ? Colors.white : AppColors.navInactive,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                color: selected ? Colors.white : AppColors.navInactive,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
              child: Text(widget.tabs[index].label),
            ),
          ],
        ),
      ),
    );
  }
}

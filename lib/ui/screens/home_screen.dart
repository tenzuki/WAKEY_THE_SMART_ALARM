import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:wakey/core/services/android_alarm_platform.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/data/models/alarm_model.dart';
import 'package:wakey/features/alarm/alarm_controller.dart';
import 'package:wakey/features/settings/settings_controller.dart';
import 'package:wakey/ui/screens/add_edit_alarm_screen.dart';
import 'package:wakey/ui/screens/alarm_ringing_screen.dart';
import 'package:wakey/ui/widgets/alarm_card.dart';
import 'package:wakey/ui/widgets/fade_in_up.dart';
import 'package:wakey/ui/widgets/grandma_character_widget.dart';
import 'package:wakey/ui/widgets/section_header.dart';
import 'package:wakey/ui/widgets/staggered_list_item.dart';
import 'package:wakey/ui/widgets/toggle_switch.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  static const route = '/home';

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _reliabilityDialogQueued = false;
  bool _reliabilityDialogShowing = false;

  Future<void> _maybeEnforceReliabilityOnboarding() async {
    if (_reliabilityDialogShowing) {
      return;
    }
    final settings = ref.read(settingsControllerProvider);
    if (settings.reliabilityOnboardingCompleted) {
      return;
    }

    final status = await AndroidAlarmPlatform.getAlarmReliabilityStatus();
    final allGood =
        status['exactAlarmEnabled'] == true &&
        status['batteryOptimizationIgnored'] == true &&
        status['notificationsEnabled'] == true &&
        status['fullScreenIntentEnabled'] == true;

    if (allGood) {
      await ref
          .read(settingsControllerProvider.notifier)
          .markReliabilityOnboardingCompleted();
      return;
    }

    if (!mounted) {
      return;
    }
    _reliabilityDialogShowing = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _AlarmReliabilityOnboardingDialog(
        onCompleted: () async {
          await ref
              .read(settingsControllerProvider.notifier)
              .markReliabilityOnboardingCompleted();
        },
      ),
    );
    _reliabilityDialogShowing = false;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    if (!settings.reliabilityOnboardingCompleted && !_reliabilityDialogQueued) {
      _reliabilityDialogQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _maybeEnforceReliabilityOnboarding();
      });
    }

    final state = ref.watch(alarmControllerProvider);
    if (state.activeSession != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed(AlarmRingingScreen.route);
      });
    }
    final alarm = _firstActiveAlarm(state.alarms);
    final nextAlarmAt = _nextAlarmDate(alarm);
    final nextLabel = nextAlarmAt == null
        ? '--:--'
        : DateFormat('h:mm a').format(nextAlarmAt);

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          SafeArea(
            child: FadeInUp(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/reference/header_logo.png',
                          height: 28,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Wakey',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _NextAlarmCard(
                      label: nextLabel,
                      alarm: alarm,
                      onToggle: alarm == null
                          ? null
                          : (value) {
                              ref
                                  .read(alarmControllerProvider.notifier)
                                  .toggleAlarm(alarm.id, value);
                            },
                    ),
                    const SizedBox(height: 14),
                    const SectionHeader(title: 'Upcoming Alarms'),
                    const SizedBox(height: 8),
                    Expanded(
                      child: state.alarms.isEmpty
                          ? const _EmptyAlarms()
                          : ListView.builder(
                              itemCount: state.alarms.length,
                              itemBuilder: (context, index) {
                                final item = state.alarms[index];
                                return StaggeredListItem(
                                  index: index,
                                  child: AlarmCard(
                                    alarm: item,
                                    onTap: () {
                                      Navigator.pushNamed(
                                        context,
                                        AddEditAlarmScreen.route,
                                        arguments: item,
                                      );
                                    },
                                    onDelete: () {
                                      ref
                                          .read(
                                            alarmControllerProvider.notifier,
                                          )
                                          .deleteAlarm(item.id);
                                    },
                                    onToggle: (value) {
                                      ref
                                          .read(
                                            alarmControllerProvider.notifier,
                                          )
                                          .toggleAlarm(item.id, value);
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const SizedBox.shrink(),
    );
  }

  AlarmModel? _firstActiveAlarm(List<AlarmModel> alarms) {
    final active = alarms.where((a) => a.isEnabled).toList();
    if (active.isEmpty) {
      return null;
    }
    active.sort((a, b) {
      final aMs = a.lastScheduledMillis ?? 1 << 62;
      final bMs = b.lastScheduledMillis ?? 1 << 62;
      return aMs.compareTo(bMs);
    });
    return active.first;
  }

  DateTime? _nextAlarmDate(AlarmModel? alarm) {
    final millis = alarm?.lastScheduledMillis;
    if (millis == null) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }
}

class _AlarmReliabilityOnboardingDialog extends StatefulWidget {
  const _AlarmReliabilityOnboardingDialog({required this.onCompleted});

  final Future<void> Function() onCompleted;

  @override
  State<_AlarmReliabilityOnboardingDialog> createState() =>
      _AlarmReliabilityOnboardingDialogState();
}

class _AlarmReliabilityOnboardingDialogState
    extends State<_AlarmReliabilityOnboardingDialog> {
  bool _loading = true;
  bool _exact = false;
  bool _battery = false;
  bool _notifications = false;
  bool _fullScreen = false;

  bool get _allGood => _exact && _battery && _notifications && _fullScreen;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final status = await AndroidAlarmPlatform.getAlarmReliabilityStatus();
    if (!mounted) {
      return;
    }
    setState(() {
      _exact = status['exactAlarmEnabled'] == true;
      _battery = status['batteryOptimizationIgnored'] == true;
      _notifications = status['notificationsEnabled'] == true;
      _fullScreen = status['fullScreenIntentEnabled'] == true;
      _loading = false;
    });
  }

  Future<void> _enableExact() async {
    await AndroidAlarmPlatform.requestExactAlarmPermission();
    await _refresh();
  }

  Future<void> _enableNotifications() async {
    final granted = await AndroidAlarmPlatform.requestNotificationPermission();
    if (!granted) {
      await AndroidAlarmPlatform.openNotificationSettings();
    }
    await _refresh();
  }

  Future<void> _enableBattery() async {
    await AndroidAlarmPlatform.openBatteryOptimizationSettings();
    await _refresh();
  }

  Future<void> _enableFullScreen() async {
    await AndroidAlarmPlatform.openFullScreenIntentSettings();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Required For Reliable Alarms'),
        content: SizedBox(
          width: 360,
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Enable all items below so alarms can break through lockscreen and other apps.',
                    ),
                    const SizedBox(height: 14),
                    _PermissionRow(
                      title: 'Exact Alarm Access',
                      enabled: _exact,
                      buttonLabel: 'Enable',
                      onTap: _enableExact,
                    ),
                    _PermissionRow(
                      title: 'Notification Access',
                      enabled: _notifications,
                      buttonLabel: 'Enable',
                      onTap: _enableNotifications,
                    ),
                    _PermissionRow(
                      title: 'Battery Optimization',
                      enabled: _battery,
                      buttonLabel: 'Allow',
                      onTap: _enableBattery,
                    ),
                    _PermissionRow(
                      title: 'Full-Screen Alarm Popup',
                      enabled: _fullScreen,
                      buttonLabel: 'Enable',
                      onTap: _enableFullScreen,
                    ),
                  ],
                ),
        ),
        actions: [
          TextButton(onPressed: _refresh, child: const Text('Re-check')),
          FilledButton(
            onPressed: _allGood
                ? () async {
                    await widget.onCompleted();
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  }
                : null,
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.title,
    required this.enabled,
    required this.buttonLabel,
    required this.onTap,
  });

  final String title;
  final bool enabled;
  final String buttonLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
        color: AppColors.surface,
      ),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.check_circle : Icons.error_outline,
            color: enabled ? AppColors.success : AppColors.angry,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: enabled ? null : onTap,
            child: Text(enabled ? 'Enabled' : buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _NextAlarmCard extends StatefulWidget {
  const _NextAlarmCard({
    required this.label,
    required this.alarm,
    required this.onToggle,
  });

  final String label;
  final AlarmModel? alarm;
  final ValueChanged<bool>? onToggle;

  @override
  State<_NextAlarmCard> createState() => _NextAlarmCardState();
}

class _NextAlarmCardState extends State<_NextAlarmCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.02,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final days = widget.alarm?.repeatDays ?? <int>[];
    final dayLabel = days.isEmpty
        ? 'One-time'
        : days.map((d) => labels[d - 1]).join(', ');
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D2B52), Color(0xFF0A1F3F)],
          ),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'NEXT ALARM',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                if (widget.alarm != null)
                  ToggleSwitch(
                    value: widget.alarm!.isEnabled,
                    onChanged: (value) => widget.onToggle?.call(value),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              widget.label,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontSize: 50,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              dayLabel,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyAlarms extends StatefulWidget {
  const _EmptyAlarms();

  @override
  State<_EmptyAlarms> createState() => _EmptyAlarmsState();
}

class _EmptyAlarmsState extends State<_EmptyAlarms>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bob;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _bob = Tween<double>(
      begin: -8,
      end: 8,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _bob,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _bob.value),
              child: child,
            ),
            child: const GrandmaCharacterWidget(
              state: GrandmaState.calm,
              height: 160,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No alarms yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add your first alarm to begin your streak.',
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

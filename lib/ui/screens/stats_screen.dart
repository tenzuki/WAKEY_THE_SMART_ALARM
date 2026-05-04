import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/features/rituals/rituals_controller.dart';
import 'package:wakey/features/stats/stats_controller.dart';
import 'package:wakey/ui/widgets/ad_banner_slot.dart';
import 'package:wakey/ui/widgets/count_up_text.dart';
import 'package:wakey/ui/widgets/section_header.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});
  static const route = '/stats';

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(statsControllerProvider);
    final monetization = ref.watch(monetizationControllerProvider);
    final ritualStreak = ref.watch(ritualStreakProvider);
    final wakeRate = stats.weeklyOnTime.where((v) => v == 1).length * 100 ~/ 7;
    final avgSleep = stats.avgSleepRating;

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
                        'Your Progress',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.success,
                                    width: 1.8,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    const Text(
                                      'Respect Level',
                                      style: TextStyle(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    CountUpText(
                                      stats.respectLevel,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                stats.respectLevel >= 70
                                    ? 'You are on fire!'
                                    : stats.respectLevel >= 40
                                    ? 'Good going!'
                                    : 'Keep it up!',
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _MetricCard(
                                value: stats.streakDays,
                                label: 'Wake Streak',
                                suffix: stats.streakDays == 1
                                    ? ' day'
                                    : ' days',
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MetricCard(
                                value: stats.totalOnTime,
                                label: 'On-time Wakes',
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MetricCard(
                                value: wakeRate,
                                label: 'Weekly Rate',
                                suffix: '%',
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (ritualStreak > 0)
                              Expanded(
                                child: _MetricCard(
                                  value: ritualStreak,
                                  label: 'Ritual Streak',
                                  suffix: ritualStreak == 1 ? ' day' : ' days',
                                  color: const Color(0xFFFF6B00),
                                ),
                              ),
                            if (ritualStreak > 0) const SizedBox(width: 8),
                            if (avgSleep > 0)
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.divider,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        '${avgSleep.toStringAsFixed(1)} *',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w900,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Avg Sleep',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Expanded(
                              child: SectionHeader(title: 'Activity'),
                            ),
                            Container(
                              height: 32,
                              width: 130,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: TabBar(
                                controller: _tabCtrl,
                                indicator: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                labelColor: Colors.white,
                                unselectedLabelColor: AppColors.textMuted,
                                labelStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                                tabs: const [
                                  Tab(text: 'Week'),
                                  Tab(text: 'Month'),
                                ],
                                dividerColor: Colors.transparent,
                                splashFactory: NoSplash.splashFactory,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 220,
                          child: TabBarView(
                            controller: _tabCtrl,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              _ChartContainer(
                                child: BarChart(
                                  _weeklyChartData(stats.weeklyOnTime),
                                ),
                              ),
                              _ChartContainer(
                                child: BarChart(
                                  _monthlyChartData(stats.monthlyOnTime),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!monetization.adsRemoved)
                          const AdBannerSlot(large: true),
                        const SizedBox(height: 16),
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

  BarChartData _weeklyChartData(List<int> weekly) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return BarChartData(
      maxY: 1.2,
      alignment: BarChartAlignment.spaceAround,
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (v, _) => Text(
              v.toInt() < 7 ? days[v.toInt()] : '',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ),
      ),
      barGroups: List.generate(
        7,
        (i) => BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: weekly[i].toDouble(),
              width: 14,
              borderRadius: BorderRadius.circular(6),
              color: AppColors.success,
            ),
          ],
        ),
      ),
    );
  }

  BarChartData _monthlyChartData(List<int> monthly) {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
    return BarChartData(
      maxY: 1.2,
      alignment: BarChartAlignment.spaceAround,
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 5,
            getTitlesWidget: (v, _) {
              final day = v.toInt() + 1;
              if (day % 5 == 0 || day == 1) {
                return Text(
                  '$day',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
      barGroups: List.generate(
        daysInMonth,
        (i) => BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: i < monthly.length ? monthly[i].toDouble() : 0,
              width: 6,
              borderRadius: BorderRadius.circular(4),
              color: AppColors.primary.withValues(alpha: 0.85),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.value,
    required this.label,
    this.suffix = '',
    this.color = AppColors.textMuted,
  });

  final int value;
  final String label;
  final String suffix;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          CountUpText(
            value,
            suffix: suffix,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ChartContainer extends StatelessWidget {
  const _ChartContainer({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: child,
    );
  }
}

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../data/habits_api.dart';
import '../state/habits_providers.dart';

String _hours(double h) =>
    h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);

/// "TODAY'S HABITS · Log" with three small cards (Umayya's dashboard).
class TodayHabitsCard extends ConsumerWidget {
  const TodayHabitsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayHabitsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          l10n.habitsToday,
          action: TextButton.icon(
            key: const ValueKey('habits-log'),
            onPressed: () => context.push(AppPaths.habitsLog),
            icon: const Icon(Icons.add, size: 16),
            label: Text(today.value == null ? l10n.habitsLog : l10n.habitsEdit),
          ),
        ),
        today.when(
          loading: () => const SizedBox(height: 80, child: LoadingView()),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(recentHabitsProvider),
          ),
          data: (d) => Row(
            children: [
              Expanded(
                child: HabitMiniCard(
                  icon: Icons.bedtime_outlined,
                  color: AppColors.purple,
                  bg: AppColors.bgPurple,
                  value: d?.sleepHours == null
                      ? '—'
                      : l10n.habitsHoursShort(_hours(d!.sleepHours!)),
                  label: l10n.habitsSleepShort,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: HabitMiniCard(
                  icon: Icons.phone_android_outlined,
                  color: AppColors.blue,
                  bg: AppColors.bgBlue,
                  value: d?.screenHours == null
                      ? '—'
                      : l10n.habitsHoursShort(_hours(d!.screenHours!)),
                  label: l10n.habitsScreenShort,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: HabitMiniCard(
                  icon: Icons.directions_walk_outlined,
                  color: AppColors.green,
                  bg: AppColors.bgGreen,
                  value: d?.steps == null ? '—' : '${d!.steps}',
                  label: l10n.habitsStepsShort,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HabitMiniCard extends StatelessWidget {
  const HabitMiniCard({
    super.key,
    required this.icon,
    required this.color,
    required this.bg,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small 7-day bar chart (Umayya's MiniHabitChart). Missing days stay empty.
class MiniHabitChart extends StatelessWidget {
  const MiniHabitChart({
    super.key,
    required this.title,
    required this.color,
    required this.values,
    required this.maxY,
    required this.noDataLabel,
  });

  final String title;
  final Color color;
  final List<double?> values;
  final double maxY;
  final String noDataLabel;

  @override
  Widget build(BuildContext context) {
    final hasData = values.any((v) => v != null);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 64,
            child: !hasData
                ? Center(
                    child: Text(
                      noDataLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                  )
                : BarChart(
                    BarChartData(
                      maxY: maxY,
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: const FlTitlesData(show: false),
                      barGroups: [
                        for (var i = 0; i < values.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: (values[i] ?? 0).clamp(0, maxY),
                                width: 7,
                                color: values[i] == null
                                    ? Colors.transparent
                                    : color,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The three 7-day mini charts side by side.
class HabitWeekCharts extends StatelessWidget {
  const HabitWeekCharts({super.key, required this.days});

  final List<HabitDay> days;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: MiniHabitChart(
            title: l10n.habitsSleepShort,
            color: AppColors.purple,
            values: last7(days, (d) => d.sleepHours),
            maxY: 12,
            noDataLabel: l10n.habitsNoData,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MiniHabitChart(
            title: l10n.habitsScreenShort,
            color: AppColors.blue,
            values: last7(days, (d) => d.screenHours),
            maxY: 14,
            noDataLabel: l10n.habitsNoData,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MiniHabitChart(
            title: l10n.habitsStepsShort,
            color: AppColors.green,
            values: last7(days, (d) => d.steps?.toDouble()),
            maxY: 15000,
            noDataLabel: l10n.habitsNoData,
          ),
        ),
      ],
    );
  }
}

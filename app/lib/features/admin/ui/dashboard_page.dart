import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';

/// Counts only (FR10.6): totals, stress level totals, daily active students,
/// content use. Any group under 5 comes back as null and shows "Hidden".
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dashboardProvider(_days));
    return AdminPage(
      title: 'Dashboard',
      subtitle: 'How MindEase is used, as totals only',
      actions: [
        SegmentedButton<int>(
          segments: [
            for (final d in const [7, 30, 90])
              ButtonSegment(
                value: d,
                label: Text('$d days', key: ValueKey('period-$d')),
              ),
          ],
          selected: {_days},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _days = s.first),
        ),
        RefreshButton(
          onPressed: () {
            ref.invalidate(dashboardProvider(_days));
            ref.invalidate(adminCountsProvider);
          },
        ),
      ],
      children: [
        const PrivacyNote(),
        const SizedBox(height: 20),
        data.when(
          loading: () => const SizedBox(height: 300, child: LoadingView()),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(dashboardProvider(_days)),
          ),
          data: (d) => _DashboardBody(d),
        ),
      ],
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody(this.d);

  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    final c = d.counts;
    final days = d.levels.days;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            StatTile(
              key: const ValueKey('stat-students'),
              label: 'Students (active accounts)',
              value: '${c['students']}',
              icon: Icons.school_outlined,
            ),
            StatTile(
              key: const ValueKey('stat-counselors'),
              label: 'Counsellors',
              value: '${c['counselors']}',
              note:
                  '${c['counselors_verified']} verified · '
                  '${c['counselors_waiting']} waiting',
              icon: Icons.verified_user_outlined,
              color: AppColors.bgPurple,
              iconColor: AppColors.purple,
            ),
            StatTile(
              key: const ValueKey('stat-active'),
              label: 'Active students ($days days)',
              value: countText(d.activeStudents),
              icon: Icons.trending_up_rounded,
            ),
            StatTile(
              key: const ValueKey('stat-reports'),
              label: 'Open reports',
              value: '${c['open_reports']}',
              icon: Icons.flag_outlined,
              color: AppColors.redBg,
              iconColor: AppColors.red,
            ),
            StatTile(
              key: const ValueKey('stat-upcoming'),
              label: 'Upcoming appointments',
              value: '${c['upcoming_appointments']}',
              icon: Icons.event_available_outlined,
              color: AppColors.bgBlue,
              iconColor: AppColors.blue,
            ),
            StatTile(
              key: const ValueKey('stat-content'),
              label: 'Published content',
              value: '${c['content_active']}',
              icon: Icons.library_books_outlined,
            ),
          ],
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, box) {
            final donut = _LevelDonut(d.levels);
            final bars = _ActiveBars(d.byDay);
            if (box.maxWidth < 900) {
              return Column(
                children: [donut, const SizedBox(height: 16), bars],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 2, child: donut),
                  const SizedBox(width: 16),
                  Expanded(flex: 3, child: bars),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        _ContentStats(d.contentStats),
      ],
    );
  }
}

typedef _Slice = (String label, int? value, Color color);

class _LevelDonut extends StatelessWidget {
  const _LevelDonut(this.t);

  final LevelTotals t;

  @override
  Widget build(BuildContext context) {
    final slices = <_Slice>[
      ('Low', t.low, AppColors.levelLow),
      ('Moderate', t.moderate, AppColors.levelModerate),
      ('High', t.high, AppColors.levelHigh),
    ];
    final shown = slices.where((s) => s.$2 != null && s.$2! > 0).toList();
    final total = shown.fold<int>(0, (sum, s) => sum + s.$2!);
    return Panel(
      key: const ValueKey('level-donut'),
      title: 'Stress level totals (last ${t.days} days)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Latest level of each student who checked in: '
            '${countText(t.students)} students.',
            style: const TextStyle(color: AppColors.textMid, fontSize: 13),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: shown.isEmpty
                ? const Center(
                    key: ValueKey('donut-empty'),
                    child: Text(
                      'Not enough check-ins to show.\n'
                      'Groups smaller than 5 are hidden.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          centerSpaceRadius: 58,
                          sectionsSpace: 2,
                          sections: [
                            for (final s in shown)
                              PieChartSectionData(
                                value: s.$2!.toDouble(),
                                color: s.$3,
                                radius: 34,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$total',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const Text(
                            'shown',
                            style: TextStyle(color: AppColors.textMid),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          for (final s in slices)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                key: ValueKey('level-${s.$1.toLowerCase()}'),
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: s.$3,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(s.$1)),
                  Text(
                    countText(s.$2),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveBars extends StatelessWidget {
  const _ActiveBars(this.days);

  final List<DayCount> days;

  @override
  Widget build(BuildContext context) {
    final hidden = days.where((d) => d.students == null).length;
    final top = days.fold<int>(0, (m, d) => math.max(m, d.students ?? 0));
    final step = days.length <= 7 ? 1 : (days.length <= 30 ? 5 : 15);
    final label = DateFormat('d MMM');
    return Panel(
      key: const ValueKey('active-bars'),
      title: 'Daily active students',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Students with a submitted check-in each day.'
            '${hidden > 0 ? ' $hidden day(s) hidden (fewer than 5).' : ''}',
            style: const TextStyle(color: AppColors.textMid, fontSize: 13),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 240,
            child: BarChart(
              BarChartData(
                maxY: math.max(5, top + 1).toDouble(),
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                      '${label.format(days[group.x].day)}\n'
                      '${countText(days[group.x].students)}',
                      const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 32),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, meta) {
                        final i = v.toInt();
                        if (i < 0 || i >= days.length) return const SizedBox();
                        if ((days.length - 1 - i) % step != 0) {
                          return const SizedBox();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            label.format(days[i].day),
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < days.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: (days[i].students ?? 0).toDouble(),
                          width: days.length <= 7
                              ? 26
                              : (days.length <= 30 ? 10 : 4),
                          color: AppColors.teal,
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

class _ContentStats extends ConsumerWidget {
  const _ContentStats(this.stats);

  final List<ContentStat> stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titles = {
      for (final c
          in ref.watch(adminContentProvider).value ?? const <AdminContent>[])
        c.id: c.titleEn,
    };
    return Panel(
      key: const ValueKey('content-stats'),
      title: 'Content use',
      child: stats.isEmpty
          ? const Text('No content yet.')
          : WideTable(
              columns: const [
                'Item',
                'Favourites',
                'Ratings',
                'Avg. stress drop',
              ],
              rows: [
                for (final s in stats)
                  DataRow(
                    cells: [
                      DataCell(Text(titles[s.contentId] ?? s.slug)),
                      DataCell(Text(countText(s.favourites))),
                      DataCell(Text(countText(s.ratings))),
                      DataCell(
                        Text(
                          s.avgImprovement == null
                              ? hiddenLabel
                              : s.avgImprovement!.toStringAsFixed(1),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}

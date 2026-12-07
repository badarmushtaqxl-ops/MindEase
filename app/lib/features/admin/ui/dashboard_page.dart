import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/admin_tokens.dart';
import '../admin_paths.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';
import 'content_form.dart';

/// Counts only (FR10.6): KPI cards, daily active students, stress level
/// totals, content use, recent activity and quick actions. Any group smaller
/// than the privacy limit comes back as null and shows "Hidden".
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  static const periods = [7, 14, 30];

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  int _days = 7;

  /// Shown while another period loads, so the page does not jump.
  Dashboard? _last;

  void _reload() {
    ref.invalidate(dashboardProvider(_days));
    ref.invalidate(adminCountsProvider);
    ref.invalidate(pendingCounselorsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dashboardProvider(_days));
    final d = data.value ?? (data.isLoading ? _last : null);
    if (data.value != null) _last = data.value;
    final demo = d?.overview.demoMode ?? false;
    return AdminPage(
      subtitle: 'How MindEase is used — totals only',
      badge: demo ? const _DemoBadge() : null,
      actions: [RefreshButton(onPressed: _reload)],
      children: [
        const PrivacyNote(),
        const SizedBox(height: AdminTokens.gap),
        if (d != null)
          _DashboardBody(
            d: d,
            days: _days,
            loading: data.isLoading,
            onPeriod: (p) => setState(() => _days = p),
            onChanged: _reload,
          )
        else if (data.hasError)
          ErrorState(error: data.error!, onRetry: _reload)
        else
          const _DashboardSkeleton(),
      ],
    );
  }
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Tooltip(
      message:
          'ADMIN_MIN_GROUP_SIZE is below 5 in this dev setup, so the small '
          'made-up demo groups are shown. Real use always hides groups under 5.',
      child: Container(
        key: const ValueKey('demo-mode'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: t.warningSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: t.warning.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.science_outlined, size: 14, color: t.warning),
            const SizedBox(width: 6),
            Text(
              'Demo mode — small groups shown',
              style: TextStyle(
                color: t.warning,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two cards side by side on a laptop, under each other when narrow.
class _TwoUp extends StatelessWidget {
  const _TwoUp({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              const SizedBox(height: AdminTokens.gap),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: left),
            const SizedBox(width: AdminTokens.gap),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.d,
    required this.days,
    required this.loading,
    required this.onPeriod,
    required this.onChanged,
  });

  final Dashboard d;
  final int days;
  final bool loading;
  final ValueChanged<int> onPeriod;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final o = d.overview;
    final min = o.minGroupSize;
    String n(String key) => countText(o[key], min);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResponsiveGrid(
          minWidth: 200,
          children: [
            KpiCard(
              key: const ValueKey('kpi-students'),
              label: 'Total students',
              value: n('students'),
              icon: Icons.school_outlined,
              onTap: () => context.go(AdminPaths.accounts),
            ),
            KpiCard(
              key: const ValueKey('kpi-active-today'),
              label: 'Active today',
              value: n('active_today'),
              icon: Icons.bolt_outlined,
              tone: Tone.success,
            ),
            KpiCard(
              key: const ValueKey('kpi-checkins'),
              label: 'Check-ins this week',
              value: n('checkins_week'),
              icon: Icons.fact_check_outlined,
              tone: Tone.info,
            ),
            KpiCard(
              key: const ValueKey('kpi-content'),
              label: 'Content items',
              value: n('content_active'),
              icon: Icons.library_books_outlined,
              tone: Tone.highlight,
              onTap: () => context.go(AdminPaths.content),
            ),
            KpiCard(
              key: const ValueKey('kpi-pending'),
              label: 'Pending counsellors',
              value: n('counselors_waiting'),
              icon: Icons.hourglass_top_rounded,
              tone: (o['counselors_waiting'] ?? 0) > 0
                  ? Tone.warning
                  : Tone.neutral,
              onTap: () => context.go(AdminPaths.accounts),
            ),
            KpiCard(
              key: const ValueKey('kpi-appointments'),
              label: 'Appointments this week',
              value: n('appointments_week'),
              icon: Icons.event_available_outlined,
              tone: Tone.accent,
              onTap: () => context.go(AdminPaths.appointments),
            ),
          ],
        ),
        const SizedBox(height: AdminTokens.gap),
        _TwoUp(
          left: _ActiveChart(
            byDay: d.byDay,
            days: days,
            loading: loading,
            minGroup: min,
            onPeriod: onPeriod,
          ),
          right: _LevelDonut(levels: d.levels, minGroup: min),
        ),
        const SizedBox(height: AdminTokens.gap),
        _TwoUp(
          left: _ContentEngagement(
            stats: d.contentStats,
            titles: d.contentTitles,
            minGroup: min,
          ),
          right: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _QuickActions(onChanged: onChanged),
              const SizedBox(height: AdminTokens.gap),
              _RecentActivity(items: d.recent),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Daily active students: smooth line + soft area, 7 / 14 / 30 days.
// ---------------------------------------------------------------------------

class _ActiveChart extends StatelessWidget {
  const _ActiveChart({
    required this.byDay,
    required this.days,
    required this.loading,
    required this.minGroup,
    required this.onPeriod,
  });

  final List<DayCount> byDay;
  final int days;
  final bool loading;
  final int minGroup;
  final ValueChanged<int> onPeriod;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shown = byDay.where((d) => d.students != null).toList();
    final hidden = byDay.length - shown.length;
    final top = shown.fold<int>(0, (m, d) => math.max(m, d.students!));
    final maxY = math.max(4, (top * 1.25).ceil()).toDouble();
    final fmt = DateFormat('d MMM');
    return Panel(
      key: const ValueKey('chart-active'),
      title: 'Daily active students',
      note: 'Students with a check-in each day, last $days days',
      icon: Icons.show_chart_rounded,
      trailing: SegmentedButton<int>(
        segments: [
          for (final p in DashboardPage.periods)
            ButtonSegment(
              value: p,
              label: Text('$p days', key: ValueKey('period-$p')),
            ),
        ],
        selected: {days},
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        onSelectionChanged: (s) => onPeriod(s.first),
      ),
      child: SizedBox(
        height: 260,
        child: shown.isEmpty
            ? EmptyState(
                message: byDay.isEmpty
                    ? 'No check-ins in this period yet.'
                    : 'Every day had fewer than $minGroup students, so the '
                          'numbers are hidden.',
                icon: Icons.show_chart_rounded,
              )
            : Stack(
                children: [
                  LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: maxY,
                      minX: 0,
                      maxX: math.max(1, byDay.length - 1).toDouble(),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: math
                            .max(1, (maxY / 4).ceil())
                            .toDouble(),
                        getDrawingHorizontalLine: (_) =>
                            FlLine(color: t.border, strokeWidth: 1),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            interval: math.max(1, (maxY / 4).ceil()).toDouble(),
                            getTitlesWidget: (v, meta) => v == meta.max
                                ? const SizedBox()
                                : Text(
                                    v.toInt().toString(),
                                    style: TextStyle(
                                      color: t.textSubtle,
                                      fontSize: 11,
                                    ),
                                  ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: days <= 7 ? 1 : (days <= 14 ? 2 : 5),
                            getTitlesWidget: (v, meta) {
                              final i = v.round();
                              if (i < 0 || i >= byDay.length || v != i) {
                                return const SizedBox();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  fmt.format(byDay[i].day),
                                  style: TextStyle(
                                    color: t.textSubtle,
                                    fontSize: 11,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => t.text,
                          getTooltipItems: (spots) => [
                            for (final s in spots)
                              LineTooltipItem(
                                '${fmt.format(byDay[s.x.toInt()].day)}\n'
                                '${s.y.toInt()} students',
                                TextStyle(
                                  color: t.surface,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            for (var i = 0; i < byDay.length; i++)
                              byDay[i].students == null
                                  ? FlSpot.nullSpot
                                  : FlSpot(
                                      i.toDouble(),
                                      byDay[i].students!.toDouble(),
                                    ),
                          ],
                          isCurved: true,
                          preventCurveOverShooting: true,
                          curveSmoothness: 0.3,
                          color: t.chartLine,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(show: byDay.length <= 14),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                t.chartArea,
                                t.chartArea.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (loading)
                    const Positioned(
                      right: 0,
                      top: 0,
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  if (hidden > 0)
                    Positioned(
                      left: 40,
                      top: 0,
                      child: Text(
                        '$hidden day(s) hidden (<$minGroup students)',
                        style: TextStyle(color: t.textSubtle, fontSize: 11),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stress level totals: donut + legend with %.
// ---------------------------------------------------------------------------

class _LevelDonut extends StatelessWidget {
  const _LevelDonut({required this.levels, required this.minGroup});

  final LevelTotals levels;
  final int minGroup;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final rows = [
      ('Low', levels.low, t.levelLow),
      ('Moderate', levels.moderate, t.levelModerate),
      ('High', levels.high, t.levelHigh),
    ];
    final total = rows.fold<int>(0, (s, r) => s + (r.$2 ?? 0));
    final pct = NumberFormat.percentPattern();
    return Panel(
      key: const ValueKey('chart-levels'),
      title: 'Stress levels',
      note: "Each student's latest level, last ${levels.days} days",
      icon: Icons.donut_large_rounded,
      child: SizedBox(
        height: 260,
        child: total == 0
            ? EmptyState(
                message:
                    'No level to show: no check-ins yet, or every group is '
                    'smaller than $minGroup.',
                icon: Icons.donut_large_rounded,
              )
            : Column(
                children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 3,
                            centerSpaceRadius: 52,
                            startDegreeOffset: -90,
                            sections: [
                              for (final r in rows)
                                if ((r.$2 ?? 0) > 0)
                                  PieChartSectionData(
                                    value: r.$2!.toDouble(),
                                    color: r.$3,
                                    radius: 26,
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
                              style: TextStyle(
                                color: t.text,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'students',
                              style: TextStyle(
                                color: t.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final r in rows)
                    Padding(
                      key: ValueKey('legend-${r.$1.toLowerCase()}'),
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: r.$3,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              r.$1,
                              style: TextStyle(color: t.text, fontSize: 13),
                            ),
                          ),
                          Text(
                            r.$2 == null
                                ? hiddenText(minGroup)
                                : '${r.$2}  ·  ${pct.format(r.$2! / total)}',
                            style: TextStyle(
                              color: r.$2 == null ? t.textSubtle : t.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Content engagement: one row per item (top 5), Views and Favourites as
// rounded horizontal bars with their numbers, and the stress rating before →
// after use (out of 10).
// ---------------------------------------------------------------------------

class _ContentEngagement extends StatelessWidget {
  const _ContentEngagement({
    required this.stats,
    required this.titles,
    required this.minGroup,
  });

  final List<ContentStat> stats;
  final Map<String, String> titles;
  final int minGroup;

  static const top = 5;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final used =
        stats
            .where((s) => (s.views ?? 0) > 0 || (s.favourites ?? 0) > 0)
            .toList()
          ..sort((a, b) {
            final v = (b.views ?? 0).compareTo(a.views ?? 0);
            return v != 0
                ? v
                : (b.favourites ?? 0).compareTo(a.favourites ?? 0);
          });
    final rows = used.take(top).toList();
    final most = rows.fold<int>(
      1,
      (m, s) => math.max(m, math.max(s.views ?? 0, s.favourites ?? 0)),
    );
    Widget legend(Color c, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 10,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: t.text,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
    final head = TextStyle(
      color: t.textMuted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    );
    return Panel(
      key: const ValueKey('content-engagement'),
      title: 'Content engagement',
      note: 'Top $top items by views',
      icon: Icons.insights_rounded,
      trailing: Wrap(
        key: const ValueKey('engagement-legend'),
        spacing: 16,
        children: [
          legend(t.chartLine, 'Views'),
          legend(t.highlight, 'Favourites'),
        ],
      ),
      child: rows.isEmpty
          ? EmptyState(
              message:
                  'No content use to show yet (or every number is smaller '
                  'than $minGroup).',
              icon: Icons.insights_rounded,
            )
          : LayoutBuilder(
              builder: (context, box) {
                final titleW = (box.maxWidth * 0.28).clamp(120.0, 220.0);
                const ratingW = 150.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SizedBox(
                            width: titleW,
                            child: Text('Content', style: head),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text('Views · Favourites', style: head),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: ratingW,
                            child: Text(
                              'Stress before → after use (out of 10)',
                              key: const ValueKey('engagement-rating-head'),
                              textAlign: TextAlign.right,
                              style: head,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(color: t.border, height: 1),
                    for (final s in rows)
                      _EngagementRow(
                        title: titles[s.contentId] ?? s.slug,
                        stat: s,
                        most: most,
                        minGroup: minGroup,
                        titleWidth: titleW,
                        ratingWidth: ratingW,
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 14,
                          color: t.textSubtle,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Students rate their stress from 1 to 10 before '
                            'and after using an item.',
                            key: const ValueKey('engagement-note'),
                            style: TextStyle(color: t.textSubtle, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _EngagementRow extends StatelessWidget {
  const _EngagementRow({
    required this.title,
    required this.stat,
    required this.most,
    required this.minGroup,
    required this.titleWidth,
    required this.ratingWidth,
  });

  final String title;
  final ContentStat stat;
  final int most;
  final int minGroup;
  final double titleWidth;
  final double ratingWidth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget bar(String name, int? n, Color c) => LayoutBuilder(
      builder: (context, box) {
        const labelW = 72.0;
        final room = math.max(0.0, box.maxWidth - labelW);
        final w = n == null || n == 0 ? 0.0 : math.max(6.0, room * n / most);
        return Row(
          key: ValueKey('bar-$name-${stat.slug}'),
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              width: w,
              height: 12,
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: labelW - 8,
              child: Text(
                n == null ? hiddenText(minGroup) : '$n',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: n == null ? t.textSubtle : t.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
    final b = stat.avgBefore, a = stat.avgAfter;
    final Widget rating;
    if (b == null || a == null) {
      rating = Text(
        'Not enough ratings yet',
        textAlign: TextAlign.right,
        style: TextStyle(color: t.textSubtle, fontSize: 12),
      );
    } else {
      final diff = b - a;
      final (change, colour) = diff > 0.05
          ? ('${diff.toStringAsFixed(1)} points lower', t.success)
          : diff < -0.05
          ? ('${(-diff).toStringAsFixed(1)} points higher', t.textMuted)
          : ('No change', t.textMuted);
      rating = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${b.toStringAsFixed(1)} → ${a.toStringAsFixed(1)}',
            style: TextStyle(
              color: t.text,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            change,
            style: TextStyle(
              color: colour,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }
    return Container(
      key: ValueKey('engagement-${stat.slug}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: titleWidth,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.text,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [
                bar('views', stat.views, t.chartLine),
                const SizedBox(height: 6),
                bar('favourites', stat.favourites, t.highlight),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: ratingWidth,
            child: Align(alignment: Alignment.centerRight, child: rating),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quick actions: approve waiting counsellors, add content.
// ---------------------------------------------------------------------------

class _QuickActions extends ConsumerWidget {
  const _QuickActions({required this.onChanged});

  final VoidCallback onChanged;

  Future<void> _approve(BuildContext context, WidgetRef ref, Account a) async {
    final ok = await confirmAction(
      context,
      title: 'Approve ${a.fullName}?',
      message:
          'They can then use the counsellor portal and students can book them.',
      confirm: 'Approve',
    );
    if (!ok || !context.mounted) return;
    await runAction(
      context,
      () => ref.read(adminApiProvider).accountAction(a.id, 'approve'),
      done: 'Counsellor approved.',
    );
    onChanged();
  }

  Future<void> _addContent(BuildContext context, WidgetRef ref) async {
    final api = ref.read(adminApiProvider);
    final saved = await showDialog<AdminContent>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ContentFormDialog(save: api.createContent),
    );
    if (saved == null || !context.mounted) return;
    ref.invalidate(adminContentProvider);
    onChanged();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final pending = ref.watch(pendingCounselorsProvider);
    return Panel(
      key: const ValueKey('quick-actions'),
      title: 'Quick actions',
      icon: Icons.flash_on_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            key: const ValueKey('quick-add-content'),
            onPressed: () => _addContent(context, ref),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add content'),
          ),
          const SizedBox(height: 14),
          Text(
            'Counsellors waiting for approval',
            style: TextStyle(
              color: t.textMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          pending.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Skeleton(height: 36),
            ),
            error: (_, _) => Text(
              'Could not load the list.',
              style: TextStyle(color: t.danger, fontSize: 13),
            ),
            data: (list) => list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: t.success,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Nobody is waiting.',
                          style: TextStyle(color: t.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (final a in list.take(4))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: t.warningSoft,
                                child: Text(
                                  a.fullName.isEmpty
                                      ? '?'
                                      : a.fullName[0].toUpperCase(),
                                  style: TextStyle(
                                    color: t.warning,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  a.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: t.text),
                                ),
                              ),
                              OutlinedButton(
                                key: ValueKey('quick-approve-${a.id}'),
                                onPressed: () => _approve(context, ref, a),
                                child: const Text('Approve'),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Recent activity feed (the last 8 log lines; no personal content).
// ---------------------------------------------------------------------------

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.items});

  final List<ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Panel(
      key: const ValueKey('recent-activity'),
      title: 'Recent activity',
      icon: Icons.history_rounded,
      trailing: TextButton(
        onPressed: () => context.go(AdminPaths.activity),
        child: const Text('See all'),
      ),
      child: items.isEmpty
          ? const EmptyState(
              message: 'Nothing has happened yet.',
              icon: Icons.history_rounded,
            )
          : Column(
              children: [
                for (final a in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        _ActivityIcon(a.category),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                humanize(a.action),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: t.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                [
                                  a.actorName ?? humanize(a.actorRole),
                                  ?a.targetName,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          agoText(a.createdAt),
                          style: TextStyle(color: t.textSubtle, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _ActivityIcon extends StatelessWidget {
  const _ActivityIcon(this.category);

  final String category;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (category) {
      'account' || 'auth' => (Icons.person_outline, Tone.info),
      'content' => (Icons.library_books_outlined, Tone.highlight),
      'appointment' || 'booking' => (Icons.event_outlined, Tone.accent),
      'moderation' || 'community' => (Icons.flag_outlined, Tone.warning),
      _ => (Icons.settings_outlined, Tone.neutral),
    };
    final (fg, bg) = context.tokens.tone(tone);
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSmall),
      ),
      child: Icon(icon, size: 16, color: fg),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading skeleton: the same shapes as the page.
// ---------------------------------------------------------------------------

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget kpi() => const HoverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: 110),
          SizedBox(height: 14),
          Skeleton(width: 70, height: 26),
          SizedBox(height: 12),
          Skeleton(width: 130, height: 12),
        ],
      ),
    );
    Widget chart() => const HoverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: 180, height: 16),
          SizedBox(height: 20),
          Skeleton(height: 220, radius: 14),
        ],
      ),
    );
    return Column(
      key: const ValueKey('dashboard-skeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResponsiveGrid(children: [for (var i = 0; i < 6; i++) kpi()]),
        const SizedBox(height: AdminTokens.gap),
        _TwoUp(left: chart(), right: chart()),
      ],
    );
  }
}

import 'dart:math' as math;

import '../../../core/motion/motion.dart';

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
import 'audit_actions.dart';
import 'content_form.dart';

/// Counts only (FR10.6): KPI cards, daily active students, stress level
/// totals, content use, recent activity and quick actions. Any group smaller
/// than the privacy limit comes back as null and shows "Hidden".
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  static const periods = [3, 7, 14, 30];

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
      actions: [LiveRefresh(onRefresh: _reload, updatedAt: d?.fetchedAt)],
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
          'ADMIN_MIN_GROUP_SIZE is below 3 in this dev setup, so the small '
          'made-up demo groups are shown. Real use always hides groups under 3.',
      child: Container(
        key: const ValueKey('demo-mode'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: t.goldSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: t.gold),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.science_outlined, size: 14, color: t.gold),
            const SizedBox(width: 6),
            Text(
              'Demo mode — small groups shown',
              style: TextStyle(
                color: t.text,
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
            ),
            KpiCard(
              key: const ValueKey('kpi-checkins'),
              label: 'Check-ins this week',
              value: n('checkins_week'),
              icon: Icons.fact_check_outlined,
            ),
            KpiCard(
              key: const ValueKey('kpi-content'),
              label: 'Content items',
              value: n('content_active'),
              icon: Icons.library_books_outlined,
              onTap: () => context.go(AdminPaths.content),
            ),
            KpiCard(
              key: const ValueKey('kpi-pending'),
              label: 'Pending counsellors',
              value: n('counselors_waiting'),
              icon: Icons.hourglass_top_rounded,
              onTap: () => context.go(AdminPaths.accounts),
            ),
            KpiCard(
              key: const ValueKey('kpi-appointments'),
              label: 'Appointments this week',
              value: n('appointments_week'),
              icon: Icons.event_available_outlined,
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
          left: _HelpfulContent(
            stats: d.contentStats,
            titles: d.contentTitles,
            types: d.contentTypes,
            minGroup: min,
          ),
          right: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AppointmentsCard(counts: d.appointments),
              const SizedBox(height: AdminTokens.gap),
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
    // Whole-number steps so the grid lines, the y numbers and the points
    // line up exactly; one step of room above the highest day.
    final step = math.max(1, (top / 4).ceil());
    final maxY = (step * ((top / step).ceil() + 1)).toDouble();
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
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? t.goldSoft : null,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(
              color: s.contains(WidgetState.selected) ? t.gold : t.border,
            ),
          ),
        ),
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
                  // The line rises from the floor when the data (or the
                  // period) arrives.
                  GrowIn(
                    key: ValueKey('grow-$days'),
                    value: 1,
                    builder: (context, g) => LineChart(
                      duration: Duration.zero,
                      LineChartData(
                        minY: 0,
                        maxY: maxY,
                        minX: 0,
                        maxX: math.max(1, byDay.length - 1).toDouble(),
                        gridData: FlGridData(
                          drawVerticalLine: false,
                          horizontalInterval: step.toDouble(),
                          getDrawingHorizontalLine: (_) =>
                              FlLine(color: t.border, strokeWidth: 1),
                        ),
                        borderData: FlBorderData(show: false),
                        // A hidden day (fewer than minGroup students) is a
                        // clear gap with a light dashed "hidden" mark.
                        extraLinesData: ExtraLinesData(
                          verticalLines: [
                            for (var i = 0; i < byDay.length; i++)
                              if (byDay[i].students == null)
                                VerticalLine(
                                  x: i.toDouble(),
                                  color: t.border,
                                  strokeWidth: 1.5,
                                  dashArray: const [4, 4],
                                  label: VerticalLineLabel(
                                    show: byDay.length <= 14,
                                    alignment: Alignment.topCenter,
                                    padding: const EdgeInsets.only(bottom: 4),
                                    style: TextStyle(
                                      color: t.textSubtle,
                                      fontSize: 10,
                                      fontStyle: FontStyle.italic,
                                    ),
                                    labelResolver: (_) => 'hidden',
                                  ),
                                ),
                          ],
                        ),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 32,
                              interval: step.toDouble(),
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
                                        byDay[i].students! * g,
                                      ),
                            ],
                            // Straight lines: every point sits exactly on
                            // its number (a curve can bulge past it).
                            isCurved: false,
                            color: t.chartLine,
                            barWidth: 3,
                            isStrokeCapRound: true,
                            // Always dots, so a day alone between hidden
                            // days is still a clear point.
                            dotData: FlDotData(
                              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                                radius: byDay.length <= 14 ? 4 : 3,
                                color: t.gold,
                                strokeWidth: 2,
                                strokeColor: t.surface,
                              ),
                            ),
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
                        '$hidden day(s) hidden (fewer than $minGroup students)',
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
                        // The ring sweeps round once from the top.
                        GrowIn(
                          value: 1,
                          builder: (context, g) => PieChart(
                            duration: Duration.zero,
                            PieChartData(
                              sectionsSpace: g < 1 ? 0 : 3,
                              centerSpaceRadius: 52,
                              startDegreeOffset: -90,
                              sections: [
                                for (final r in rows)
                                  if ((r.$2 ?? 0) > 0)
                                    PieChartSectionData(
                                      value: r.$2! * g,
                                      color: r.$3,
                                      radius: 26,
                                      showTitle: false,
                                    ),
                                if (g < 1)
                                  PieChartSectionData(
                                    value: total * (1 - g),
                                    color: Colors.transparent,
                                    radius: 26,
                                    showTitle: false,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CountUp(
                              value: total.toDouble(),
                              format: (v) => v.round().toString(),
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: t.text, fontSize: 13),
                            ),
                          ),
                          if (r.$2 == null)
                            // On the right, like the numbers; wraps rather
                            // than "…" in a narrow card.
                            ConstrainedBox(
                              key: ValueKey(
                                'legend-hidden-${r.$1.toLowerCase()}',
                              ),
                              constraints: const BoxConstraints(maxWidth: 190),
                              child: HiddenValue(
                                text: hiddenText(minGroup),
                                minGroup: minGroup,
                                fontSize: 12.5,
                              ),
                            )
                          else
                            Text(
                              '${r.$2}  ·  ${pct.format(r.$2! / total)}',
                              style: TextStyle(
                                color: t.text,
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
// Most helpful content (top 5): type icon, title, how often it is opened,
// ONE plain badge "x% calmer after use", one thin bar for how often opened.
// ---------------------------------------------------------------------------

/// "34% calmer after use": how much the average stress rating (1–10) dropped,
/// as a share of the rating before. null = too few ratings.
int? calmerPercent(double? before, double? after) {
  if (before == null || after == null || before <= 0) return null;
  return ((before - after) / before * 100).round();
}

IconData contentTypeIcon(String? type) => switch (type) {
  'exercise' => Icons.air_rounded,
  'recitation' => Icons.menu_book_rounded,
  'video' => Icons.play_circle_outline_rounded,
  'music' => Icons.music_note_rounded,
  'article' => Icons.article_outlined,
  'story' => Icons.auto_stories_outlined,
  _ => Icons.spa_outlined,
};

class _HelpfulContent extends StatelessWidget {
  const _HelpfulContent({
    required this.stats,
    required this.titles,
    required this.types,
    required this.minGroup,
  });

  final List<ContentStat> stats;
  final Map<String, String> titles;
  final Map<String, String> types;
  final int minGroup;

  static const top = 5;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final rows =
        (stats
                .where((s) => (s.views ?? 0) > 0 || (s.favourites ?? 0) > 0)
                .toList()
              ..sort((a, b) {
                final v = (b.views ?? 0).compareTo(a.views ?? 0);
                return v != 0
                    ? v
                    : (b.favourites ?? 0).compareTo(a.favourites ?? 0);
              }))
            .take(top)
            .toList();
    final most = rows.fold<int>(1, (m, s) => math.max(m, s.views ?? 0));
    return Panel(
      key: const ValueKey('helpful-content'),
      title: 'Most helpful content',
      note: 'The $top items students open most',
      icon: Icons.favorite_border_rounded,
      child: rows.isEmpty
          ? EmptyState(
              message:
                  'No content use to show yet (or every number is smaller '
                  'than $minGroup).',
              icon: Icons.favorite_border_rounded,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in rows)
                  _HelpfulRow(
                    title: titles[s.contentId] ?? s.slug,
                    type: types[s.contentId],
                    stat: s,
                    most: most,
                    minGroup: minGroup,
                  ),
                const SizedBox(height: 14),
                Text(
                  "Calmer = how much students' own stress rating (1–10) "
                  'dropped after using it.',
                  key: const ValueKey('helpful-note'),
                  style: TextStyle(color: t.textSubtle, fontSize: 12),
                ),
              ],
            ),
    );
  }
}

class _HelpfulRow extends StatelessWidget {
  const _HelpfulRow({
    required this.title,
    required this.type,
    required this.stat,
    required this.most,
    required this.minGroup,
  });

  final String title;
  final String? type;
  final ContentStat stat;
  final int most;
  final int minGroup;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final v = stat.views, f = stat.favourites;
    final opened = v == null
        ? 'Opened by fewer than $minGroup'
        : 'Opened $v ${v == 1 ? 'time' : 'times'}';
    final favs = f == null
        ? 'few favourites'
        : '$f ${f == 1 ? 'favourite' : 'favourites'}';
    final pct = calmerPercent(stat.avgBefore, stat.avgAfter);
    final (badge, fg, bg) = pct == null
        ? ('Not enough ratings yet', t.textMuted, t.surfaceMuted)
        : pct > 0
        ? ('$pct% calmer after use', t.success, t.successSoft)
        : ('Not calmer yet', t.textMuted, t.surfaceMuted);
    return Padding(
      key: ValueKey('helpful-${stat.slug}'),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(contentTypeIcon(type), size: 18, color: t.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$opened · $favs',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                key: ValueKey('calmer-${stat.slug}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 48),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: GrowIn(
                value: (v ?? 0) / most,
                builder: (context, x) => LinearProgressIndicator(
                  key: ValueKey('opened-bar-${stat.slug}'),
                  value: x,
                  minHeight: 4,
                  color: t.accent,
                  backgroundColor: t.surfaceMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quick actions: approve waiting counsellors, add content.
// ---------------------------------------------------------------------------

/// Appointments by status: one bar split by status, then the numbers.
class _AppointmentsCard extends StatelessWidget {
  const _AppointmentsCard({required this.counts});

  final AppointmentCounts counts;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final rows = [
      ('Pending', counts['pending'], t.warning),
      ('Confirmed', counts['confirmed'], t.info),
      ('Completed', counts['completed'], t.success),
      ('Cancelled', counts['cancelled'] + counts['rejected'], t.textSubtle),
    ];
    final total = rows.fold<int>(0, (a, r) => a + r.$2);
    return Panel(
      key: const ValueKey('appointments-card'),
      title: 'Appointments',
      icon: Icons.event_note_outlined,
      trailing: TextButton(
        key: const ValueKey('appointments-view-all'),
        onPressed: () => context.go(AdminPaths.appointments),
        child: const Text('View all'),
      ),
      child: total == 0
          ? const EmptyState(
              message: 'No appointments yet.',
              icon: Icons.event_busy_outlined,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${counts['upcoming']}',
                        style: TextStyle(
                          color: t.text,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(
                        text: '  upcoming  ·  $total in all',
                        style: TextStyle(color: t.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                  key: const ValueKey('appointments-upcoming'),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 10,
                    child: Row(
                      children: [
                        for (final r in rows)
                          if (r.$2 > 0)
                            Expanded(
                              flex: r.$2,
                              child: ColoredBox(color: r.$3),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 18,
                  runSpacing: 8,
                  children: [
                    for (final r in rows)
                      Row(
                        key: ValueKey('appt-${r.$1.toLowerCase()}'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: r.$3,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${r.$1} ${r.$2}',
                            style: TextStyle(color: t.text, fontSize: 13),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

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
      () => ref.read(adminApiProvider).userAction(a.id, 'approve'),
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

  final List<AuditItem> items;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Panel(
      key: const ValueKey('recent-activity'),
      title: 'Recent activity',
      icon: Icons.history_rounded,
      trailing: TextButton(
        onPressed: () => context.go(AdminPaths.activity),
        key: const ValueKey('activity-view-all'),
        child: const Text('View all'),
      ),
      child: items.isEmpty
          ? const EmptyState(
              message: 'Nothing has happened yet.',
              icon: Icons.history_rounded,
            )
          : Column(
              children: [
                for (final a in items.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        _ActivityIcon(a.action),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auditLook(a.action).label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: t.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                [a.who, ?a.target].join(' · '),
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
  const _ActivityIcon(this.action);

  final String action;

  @override
  Widget build(BuildContext context) {
    final look = auditLook(action);
    final (fg, bg) = context.tokens.tone(look.tone);
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSmall),
      ),
      child: Icon(look.icon, size: 16, color: fg),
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

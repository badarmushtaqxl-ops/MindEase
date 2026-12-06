import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/day_key.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/stress_gauge.dart';
import '../data/trends_api.dart';

/// M4 — 7-day / 30-day stress trend (Umayya's StressTrendChartCard), from
/// GET /api/v1/trends. Days without a check-in are gaps, never zeros.
class TrendChartCard extends ConsumerStatefulWidget {
  const TrendChartCard({super.key});

  @override
  ConsumerState<TrendChartCard> createState() => _TrendChartCardState();
}

class _TrendChartCardState extends ConsumerState<TrendChartCard> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trends = ref.watch(trendsProvider(_days));
    return AppCard(
      key: const ValueKey('trend-card'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.trendsTitle(_days).toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              SegmentedButton<int>(
                key: const ValueKey('trend-days'),
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  selectedBackgroundColor: AppColors.teal,
                  selectedForegroundColor: Colors.white,
                ),
                segments: [
                  ButtonSegment(value: 7, label: Text(l10n.trends7d)),
                  ButtonSegment(value: 30, label: Text(l10n.trends30d)),
                ],
                selected: {_days},
                onSelectionChanged: (s) => setState(() => _days = s.first),
              ),
            ],
          ),
          const SizedBox(height: 12),
          trends.when(
            loading: () => const SizedBox(height: 130, child: LoadingView()),
            error: (e, _) => ErrorView(
              error: e,
              onRetry: () => ref.invalidate(trendsProvider(_days)),
            ),
            data: (t) => t.points.isEmpty
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 24,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bgCream,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderGreen),
                    ),
                    child: Text(
                      l10n.trendsEmpty,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMid,
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 140, child: _Chart(trends: t)),
                      if (t.average != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          l10n.trendsAverage(StressGauge.format(t.average!)),
                          key: const ValueKey('trend-average'),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMid,
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.trends});

  final Trends trends;

  /// Splits the days into runs of days that have a point (gaps stay gaps).
  List<List<FlSpot>> _segments() {
    final t = today();
    final byDay = {for (final p in trends.points) dayKey(p.date): p.score};
    final segments = <List<FlSpot>>[];
    var current = <FlSpot>[];
    for (var i = 0; i < trends.days; i++) {
      final d = t.subtract(Duration(days: trends.days - 1 - i));
      final v = byDay[dayKey(d)];
      if (v != null) {
        current.add(FlSpot(i.toDouble(), v));
      } else if (current.isNotEmpty) {
        segments.add(current);
        current = [];
      }
    }
    if (current.isNotEmpty) segments.add(current);
    return segments;
  }

  @override
  Widget build(BuildContext context) {
    final days = trends.days;
    final t = today();
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (days - 1).toDouble(),
        minY: 0,
        maxY: 100,
        lineTouchData: const LineTouchData(enabled: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.borderLight, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 50,
              getTitlesWidget: (v, _) => Text(
                '${v.toInt()}',
                style: const TextStyle(fontSize: 10, color: AppColors.textGray),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: days == 7 ? 1 : 7,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= days) return const SizedBox();
                final d = t.subtract(Duration(days: days - 1 - i));
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${d.day}/${d.month}',
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppColors.textMid,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          for (final seg in _segments())
            LineChartBarData(
              spots: seg,
              isCurved: seg.length > 2,
              preventCurveOverShooting: true,
              color: AppColors.teal,
              barWidth: 2.5,
              dotData: FlDotData(
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 3.5,
                  color: AppColors.teal,
                  strokeWidth: 1.5,
                  strokeColor: Colors.white,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.tealLight.withAlpha(60),
              ),
            ),
        ],
      ),
    );
  }
}

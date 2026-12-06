// lib/widgets/common/weekly_trend_chart.dart
// MindEase – Date-based 7-day / 30-day stress trend & small habit charts using fl_chart.
// Gaps are shown as gaps, never zeros.

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../../models/app_models.dart';
import '../../theme/app_theme.dart';

class StressTrendChartCard extends StatefulWidget {
  final List<StressAssessment> assessments;

  const StressTrendChartCard({super.key, required this.assessments});

  @override
  State<StressTrendChartCard> createState() => _StressTrendChartCardState();
}

class _StressTrendChartCardState extends State<StressTrendChartCard> {
  int _days = 7; // 7 or 30

  /// Maps each day index [0.._days-1] to the day's last 'combined' score, or null if no entry.
  List<int?> _buildDailySeries() {
    final now = DateTime.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);

    // Filter to 'combined' assessments; assessments are ordered newest-first.
    final byDate = <String, int>{};
    for (final a in widget.assessments) {
      if (a.kind != 'combined') continue;
      final parsed = DateTime.tryParse(a.date)?.toLocal();
      if (parsed == null) continue;
      final key = localDateStr(parsed);
      // Since assessments are newest-first, first seen is the day's last combined score.
      byDate.putIfAbsent(key, () => a.score);
    }

    return List.generate(_days, (i) {
      final d = today.subtract(Duration(days: _days - 1 - i));
      return byDate[localDateStr(d)];
    });
  }

  /// Splits non-null points into contiguous segments so missing days render as gaps.
  List<List<FlSpot>> _contiguousSegments(List<int?> series) {
    final segments = <List<FlSpot>>[];
    var current = <FlSpot>[];
    for (var i = 0; i < series.length; i++) {
      final val = series[i];
      if (val != null) {
        current.add(FlSpot(i.toDouble(), val.toDouble()));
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
    final series = _buildDailySeries();
    final segments = _contiguousSegments(series);
    final hasAny = segments.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'LAST $_days DAYS',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
                letterSpacing: 0.8,
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: AppColors.bgCream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderGreen),
              ),
              padding: const EdgeInsets.all(2),
              child: Row(
                children: [7, 30].map((d) {
                  final active = _days == d;
                  return GestureDetector(
                    onTap: () => setState(() => _days = d),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: active ? AppColors.teal : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${d}d',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: active ? Colors.white : AppColors.textMid,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!hasAny)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.bgCream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderGreen),
            ),
            child: const Text(
              'Your progress will appear here as you log daily habits and assessments.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.textMid),
            ),
          )
        else
          SizedBox(
            height: 130,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (_days - 1).toDouble(),
                minY: 0,
                maxY: 100,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AppColors.borderLight,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 50,
                      getTitlesWidget: (v, _) => Text(
                        v.toInt().toString(),
                        style: const TextStyle(
                            fontSize: 9, color: AppColors.textGray),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: _days == 7 ? 1 : 7,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= _days) return const SizedBox();
                        final d = DateTime.now()
                            .toLocal()
                            .subtract(Duration(days: _days - 1 - idx));
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            _days == 7
                                ? [
                                    'M',
                                    'T',
                                    'W',
                                    'T',
                                    'F',
                                    'S',
                                    'S'
                                  ][d.weekday - 1]
                                : '${d.day}/${d.month}',
                            style: const TextStyle(
                                fontSize: 9, color: AppColors.textMid),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: segments
                    .map(
                      (seg) => LineChartBarData(
                        spots: seg,
                        isCurved: seg.length > 2,
                        color: AppColors.teal,
                        barWidth: 2.5,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (_, __, ___, ____) =>
                              FlDotCirclePainter(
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
                    )
                    .toList(),
              ),
            ),
          ),
      ],
    );
  }
}

/// Small 7-day habit spark-bar chart for Sleep, Screen Time, or Steps (skips null days).
class MiniHabitChart extends StatelessWidget {
  final String title;
  final String unit;
  final Color color;
  final List<double?> values; // 7 entries oldest -> newest
  final double maxY;

  const MiniHabitChart({
    super.key,
    required this.title,
    required this.unit,
    required this.color,
    required this.values,
    required this.maxY,
  });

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
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          if (!hasData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No data',
                  style: TextStyle(fontSize: 10, color: AppColors.textGray),
                ),
              ),
            )
          else
            SizedBox(
              height: 64,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  barGroups: List.generate(values.length, (i) {
                    final v = values[i];
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: v ?? 0,
                          width: 8,
                          color: v == null ? Colors.transparent : color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

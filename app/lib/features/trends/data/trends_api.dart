import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/stress_level.dart';
import '../../../core/providers.dart';

class TrendPoint {
  const TrendPoint({
    required this.date,
    required this.resultId,
    required this.score,
    required this.level,
  });

  factory TrendPoint.fromJson(Map<String, dynamic> j) => TrendPoint(
    date: DateTime.parse(j['checkin_date'] as String),
    resultId: '${j['result_id']}',
    score: (j['final_score'] as num).toDouble(),
    level: StressLevel.parse(j['level']),
  );

  final DateTime date;
  final String resultId;
  final double score;
  final StressLevel level;
}

/// M4 — one point per day (that day's latest check-in, rule 21b).
class Trends {
  const Trends({required this.days, required this.points, this.average});

  factory Trends.fromJson(Map<String, dynamic> j) => Trends(
    days: j['days'] as int,
    points: [
      for (final p in j['points'] as List)
        TrendPoint.fromJson(Map<String, dynamic>.from(p as Map)),
    ],
    average: (j['average'] as num?)?.toDouble(),
  );

  final int days;
  final List<TrendPoint> points;
  final double? average;
}

class TrendsApi {
  const TrendsApi(this._api);

  final ApiClient _api;

  Future<Trends> get(int days) async => Trends.fromJson(
    Map<String, dynamic>.from(
      await _api.get('/api/v1/trends', query: {'days': days}) as Map,
    ),
  );
}

final trendsApiProvider = Provider<TrendsApi>(
  (ref) => TrendsApi(ref.watch(apiClientProvider)),
);

/// 7 or 30 days.
final trendsProvider = FutureProvider.autoDispose.family<Trends, int>(
  (ref, days) => ref.watch(trendsApiProvider).get(days),
);

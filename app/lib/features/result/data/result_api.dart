import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/stress_level.dart';
import '../../../core/providers.dart';

/// The combined result of a check-in, exactly as the backend saved it:
/// S = weights × (Q, D, H) re-balanced over the parts that exist, and the
/// level from the fixed rules (app/scoring/). The app only shows it.
class CombinedResult {
  const CombinedResult({
    required this.resultId,
    required this.assessmentId,
    required this.date,
    required this.qScore,
    required this.dScore,
    required this.hScore,
    required this.weights,
    required this.finalScore,
    required this.level,
  });

  factory CombinedResult.fromJson(Map<String, dynamic> j) => CombinedResult(
    resultId: '${j['result_id']}',
    assessmentId: '${j['assessment_id']}',
    date: DateTime.parse(j['checkin_date'] as String),
    qScore: (j['q_score'] as num).toDouble(),
    dScore: (j['d_score'] as num?)?.toDouble(),
    hScore: (j['h_score'] as num?)?.toDouble(),
    weights: {
      for (final e in ((j['weights_used'] as Map?) ?? const {}).entries)
        '${e.key}': (e.value as num).toDouble(),
    },
    finalScore: (j['final_score'] as num).toDouble(),
    level: StressLevel.parse(j['level']),
  );

  final String resultId;
  final String assessmentId;
  final DateTime date;
  final double qScore;

  /// null = diary skipped (or not scored).
  final double? dScore;

  /// null = every habit skipped.
  final double? hScore;

  /// The weights actually used, e.g. {"q": 0.625, "d": 0.375} (rule 19).
  final Map<String, double> weights;
  final double finalScore;
  final StressLevel level;
}

class ResultApi {
  const ResultApi(this._api);

  final ApiClient _api;

  /// Makes the result of a submitted check-in (once; later calls return the
  /// same saved result).
  Future<CombinedResult> forCheckin(String assessmentId) async =>
      CombinedResult.fromJson(
        Map<String, dynamic>.from(
          await _api.post('/api/v1/checkins/$assessmentId/result') as Map,
        ),
      );

  /// A saved result, unchanged.
  Future<CombinedResult> saved(String resultId) async =>
      CombinedResult.fromJson(
        Map<String, dynamic>.from(
          await _api.get('/api/v1/results/$resultId') as Map,
        ),
      );
}

final resultApiProvider = Provider<ResultApi>(
  (ref) => ResultApi(ref.watch(apiClientProvider)),
);

/// Which result to show: today's check-in (by assessment) or a saved one.
typedef ResultKey = ({String? assessmentId, String? resultId});

final combinedResultProvider = FutureProvider.autoDispose
    .family<CombinedResult, ResultKey>((ref, key) {
      final api = ref.watch(resultApiProvider);
      return key.resultId != null
          ? api.saved(key.resultId!)
          : api.forCheckin(key.assessmentId!);
    });

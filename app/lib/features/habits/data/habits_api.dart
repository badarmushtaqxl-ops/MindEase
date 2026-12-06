import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/day_key.dart';
import '../../../core/providers.dart';

/// One day's habits (M3). A skipped habit is null — never 0.
class HabitDay {
  const HabitDay({
    required this.date,
    this.sleepHours,
    this.screenHours,
    this.steps,
    this.parts = const {},
    this.hScore,
  });

  factory HabitDay.fromJson(Map<String, dynamic> j) => HabitDay(
    date: DateTime.parse(j['log_date'] as String),
    sleepHours: (j['sleep_hours'] as num?)?.toDouble(),
    screenHours: (j['screen_hours'] as num?)?.toDouble(),
    steps: (j['steps'] as num?)?.toInt(),
    parts: {
      for (final e in ((j['parts'] as Map?) ?? const {}).entries)
        '${e.key}': (e.value as num).toDouble(),
    },
    hScore: (j['h_score'] as num?)?.toDouble(),
  );

  final DateTime date;
  final double? sleepHours;
  final double? screenHours;
  final int? steps;

  /// Sub-scores 0–100 the backend gave each habit entered (her curves).
  final Map<String, double> parts;
  final double? hScore;
}

/// Habit limits, the same as the backend's (app/scoring/constants.py);
/// the backend checks them again.
class HabitLimits {
  const HabitLimits._();
  static const sleepHoursMax = 24.0;
  static const screenHoursMax = 24.0;
  static const stepsMax = 100000;
}

class HabitsApi {
  const HabitsApi(this._api);

  final ApiClient _api;

  /// The days with habits in the last [days] days, newest first.
  Future<List<HabitDay>> recent({int days = 7}) async {
    final data = await _api.get('/api/v1/habits', query: {'days': days});
    return [
      for (final j in data as List)
        HabitDay.fromJson(Map<String, dynamic>.from(j as Map)),
    ];
  }

  /// Saves (or edits) one day. At least one habit must be given.
  Future<HabitDay> save(
    DateTime day, {
    double? sleepHours,
    double? screenHours,
    int? steps,
  }) async => HabitDay.fromJson(
    Map<String, dynamic>.from(
      await _api.put(
        '/api/v1/habits/${dayKey(day)}',
        body: {
          'sleep_hours': sleepHours,
          'screen_hours': screenHours,
          'steps': steps,
          'source': 'manual',
        },
      ) as Map,
    ),
  );
}

final habitsApiProvider = Provider<HabitsApi>(
  (ref) => HabitsApi(ref.watch(apiClientProvider)),
);

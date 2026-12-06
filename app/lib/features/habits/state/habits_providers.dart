import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/day_key.dart';
import '../data/habits_api.dart';

/// The last 7 days that have habits (newest first).
final recentHabitsProvider = FutureProvider.autoDispose<List<HabitDay>>(
  (ref) => ref.watch(habitsApiProvider).recent(days: 7),
);

/// Today's habits, or null if none saved yet.
final todayHabitsProvider = FutureProvider.autoDispose<HabitDay?>((ref) async {
  final days = await ref.watch(recentHabitsProvider.future);
  final key = dayKey(today());
  return days.where((d) => dayKey(d.date) == key).firstOrNull;
});

/// 7 values for a mini chart, oldest → newest; null = no entry that day.
List<double?> last7(List<HabitDay> days, double? Function(HabitDay) pick) {
  final byDay = {for (final d in days) dayKey(d.date): d};
  final t = today();
  return List.generate(7, (i) {
    final d = byDay[dayKey(t.subtract(Duration(days: 6 - i)))];
    return d == null ? null : pick(d);
  });
}

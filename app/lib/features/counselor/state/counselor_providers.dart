import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/counselor_api.dart';

/// Verified → portal; not yet → the waiting screen.
final portalAccessProvider = FutureProvider.autoDispose<PortalAccess>(
  (ref) => ref.watch(counselorApiProvider).access(),
);

final sessionsProvider = FutureProvider.autoDispose<List<Session>>(
  (ref) => ref.watch(counselorApiProvider).sessions(),
);

final sharedStudentsProvider = FutureProvider.autoDispose<List<SharedStudent>>(
  (ref) => ref.watch(counselorApiProvider).students(),
);

final studentLevelsProvider = FutureProvider.autoDispose
    .family<List<LevelPoint>, String>(
      (ref, id) => ref.watch(counselorApiProvider).levels(id),
    );

final notesProvider = FutureProvider.autoDispose<List<SessionNote>>(
  (ref) => ref.watch(counselorApiProvider).notes(),
);

/// The sessions split the way the screens show them.
class SessionGroups {
  SessionGroups(List<Session> all, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    for (final s in all) {
      switch (s.status) {
        case 'pending':
          if (s.startsAt.isAfter(now)) pending.add(s);
        case 'confirmed':
          if (s.endsAt.isAfter(now)) {
            upcoming.add(s);
            final d = DateTime(
              s.startsAt.year,
              s.startsAt.month,
              s.startsAt.day,
            );
            if (d == today) todayCount++;
          } else {
            toComplete.add(s);
          }
        default:
          past.add(s);
      }
    }
    int byTime(Session a, Session b) => a.startsAt.compareTo(b.startsAt);
    pending.sort(byTime);
    upcoming.sort(byTime);
    toComplete.sort(byTime);
    past.sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  /// Requests still waiting for my answer (expired ones are left out).
  final pending = <Session>[];

  /// Confirmed, not over yet.
  final upcoming = <Session>[];

  /// Confirmed and over: waiting to be marked completed.
  final toComplete = <Session>[];

  /// Completed, rejected, cancelled.
  final past = <Session>[];
  int todayCount = 0;

  /// Students I may write a note about: a confirmed or completed session
  /// with me (the database checks this again). id → name.
  static Map<String, String> noteStudents(List<Session> all) => {
    for (final s in all)
      if (s.status == 'confirmed' || s.status == 'completed')
        s.studentId: s.studentName ?? '',
  };
}

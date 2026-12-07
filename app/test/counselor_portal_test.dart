import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/models/stress_level.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/core/routing/app_paths.dart';
import 'package:mindease/features/counselor/counselor.dart';
import 'package:mindease/features/counselor/data/counselor_api.dart';

import 'support/demo_backend.dart';
import 'support/fake_api_client.dart';
import 'support/test_app.dart';

Finder key(String k) => find.byKey(ValueKey(k));

final _now = DateTime.now();

/// A request, an upcoming session, one that is over, and an old one.
List<Map<String, Object?>> counselorSessions() => [
  appointment(
    'p1',
    'pending',
    fee: 1500,
    note: 'Made-up: exam stress',
    startsAt: _now.add(const Duration(days: 2)),
  ),
  appointment(
    'u1',
    'confirmed',
    link: 'https://meet.jit.si/demo-room',
    startsAt: _now.add(const Duration(days: 1)),
  ),
  appointment(
    'd1',
    'confirmed',
    startsAt: _now.subtract(const Duration(days: 2)),
  ),
  appointment(
    'x1',
    'completed',
    startsAt: _now.subtract(const Duration(days: 9)),
  ),
];

RoutedApiClient counselorApi([Map<String, Object?>? extra]) => RoutedApiClient({
  'GET /api/v1/me': {'id': 'c1', 'role': 'counselor'},
  ...counselorDemoRoutes(),
  'GET /api/v1/notifications': <Object?>[],
  'POST /api/v1/notifications/read-all': {'marked': 0},
  'GET /api/v1/appointments': counselorSessions(),
  'POST /api/v1/appointments/p1/accept': appointment('p1', 'confirmed'),
  'POST /api/v1/appointments/p1/reject': appointment('p1', 'rejected'),
  'POST /api/v1/appointments/d1/complete': appointment('d1', 'completed'),
  'POST /api/v1/counselor/notes': {'id': 'n2'},
  'PUT /api/v1/counselor/notes/n1': {'id': 'n1'},
  'DELETE /api/v1/counselor/notes/n1': null,
  ...?extra,
});

Future<(RoutedApiClient, FakeAuthService)> openPortal(
  WidgetTester tester, {
  String path = AppPaths.counselorHome,
  RoutedApiClient? api,
}) async {
  tester.view.physicalSize = const Size(400, 900) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final backend = api ?? counselorApi();
  final auth = FakeAuthService();
  await pumpRoutes(
    tester,
    initial: path,
    routes: counselorRoutes(),
    api: backend,
    overrides: [authServiceProvider.overrideWithValue(auth)],
  );
  return (backend, auth);
}

Future<void> openTab(WidgetTester tester, IconData icon) async {
  await tester.tap(find.byIcon(icon).last);
  await tester.pumpAndSettle();
}

void main() {
  group('waiting for approval (rule 11)', () {
    testWidgets(
      'a counselor the admin has not verified sees only the waiting screen',
      (tester) async {
        final api = counselorApi({
          'GET /api/v1/counselor/profile': {
            'user_id': 'c2',
            'title': 'Student Counselor',
            'specialization': '',
            'bio': '',
            'fee_pkr': 1500,
            'session_types': ['video'],
            'languages': ['en'],
            'verified': false,
          },
        });
        final (_, auth) = await openPortal(tester, api: api);
        expect(key('counselor-waiting'), findsOneWidget);
        expect(find.text('Waiting for approval'), findsOneWidget);
        expect(find.text('Student Counselor'), findsOneWidget);
        expect(find.text('PKR 1500'), findsOneWidget);
        // No tabs, no bookings, no students are even asked for.
        expect(key('counselor-tabs'), findsNothing);
        expect(api.calls, isNot(contains('GET /api/v1/appointments')));
        expect(api.calls, isNot(contains('GET /api/v1/counselor/students')));

        await tapKey(tester, 'waiting-check');
        expect(
          api.calls.where((c) => c == 'GET /api/v1/counselor/profile'),
          hasLength(2),
        );

        await tapKey(tester, 'counselor-logout');
        await tester.tap(key('logout-confirm'));
        await tester.pumpAndSettle();
        expect(auth.actions, ['signOut']);
      },
    );

    testWidgets('no profile card yet: also the waiting screen', (tester) async {
      await openPortal(
        tester,
        api: counselorApi({
          'GET /api/v1/counselor/profile': const ApiException(
            code: 'counselor_profile_missing',
            message: 'Please fill in your counselor profile.',
            statusCode: 404,
          ),
        }),
      );
      expect(key('counselor-waiting'), findsOneWidget);
      expect(key('counselor-tabs'), findsNothing);
    });
  });

  group('home: requests', () {
    testWidgets('numbers, the request with its fee badge and note', (
      tester,
    ) async {
      await openPortal(tester);
      expect(key('counselor-tabs'), findsOneWidget);
      expect(
        find.descendant(of: key('stat-requests'), matching: find.text('1')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: key('stat-sharing'), matching: find.text('1')),
        findsOneWidget,
      );
      expect(key('session-p1'), findsOneWidget);
      expect(find.text('PKR 1500 · Not paid yet'), findsOneWidget);
      expect(find.text("Student's note: Made-up: exam stress"), findsOneWidget);
      expect(key('session-u1'), findsOneWidget); // upcoming
    });

    testWidgets('accept with a meeting link', (tester) async {
      final (api, _) = await openPortal(tester);
      await tapKey(tester, 'accept-p1');
      await tester.enterText(key('accept-link'), 'https://meet.jit.si/room-1');
      await tester.tap(key('accept-confirm'));
      await tester.pumpAndSettle();
      expect(api.bodies['POST /api/v1/appointments/p1/accept'], {
        'meeting_link': 'https://meet.jit.si/room-1',
      });
      expect(
        find.text('Session accepted. The student is told.'),
        findsOneWidget,
      );
      // The list is loaded again.
      expect(
        api.calls.where((c) => c == 'GET /api/v1/appointments'),
        hasLength(2),
      );
    });

    testWidgets('a link that is not https is refused before sending', (
      tester,
    ) async {
      final (api, _) = await openPortal(tester);
      await tapKey(tester, 'accept-p1');
      await tester.enterText(key('accept-link'), 'http://meet.example.org');
      await tester.tap(key('accept-confirm'));
      await tester.pumpAndSettle();
      expect(find.text('The link must start with https://'), findsOneWidget);
      expect(api.calls, isNot(contains('POST /api/v1/appointments/p1/accept')));
    });

    testWidgets('accept without a link sends no link', (tester) async {
      final (api, _) = await openPortal(tester);
      await tapKey(tester, 'accept-p1');
      await tester.tap(key('accept-confirm'));
      await tester.pumpAndSettle();
      expect(api.bodies['POST /api/v1/appointments/p1/accept'], isEmpty);
    });

    testWidgets('decline asks first', (tester) async {
      final (api, _) = await openPortal(tester);
      await tapKey(tester, 'decline-p1');
      expect(find.text('Decline this request?'), findsOneWidget);
      await tester.tap(key('decline-confirm'));
      await tester.pumpAndSettle();
      expect(api.calls, contains('POST /api/v1/appointments/p1/reject'));
      expect(
        find.text('Request declined. The student is told.'),
        findsOneWidget,
      );
    });

    testWidgets('changed by someone else first: says so and reloads', (
      tester,
    ) async {
      final (api, _) = await openPortal(
        tester,
        api: counselorApi({
          'POST /api/v1/appointments/p1/reject': const ApiException(
            code: 'status_change_not_allowed',
            message: 'x',
            statusCode: 409,
          ),
        }),
      );
      await tapKey(tester, 'decline-p1');
      await tester.tap(key('decline-confirm'));
      await tester.pumpAndSettle();
      expect(
        find.text('This session cannot be changed now. The list is updated.'),
        findsOneWidget,
      );
      expect(
        api.calls.where((c) => c == 'GET /api/v1/appointments'),
        hasLength(2),
      );
    });
  });

  testWidgets('sessions: upcoming with Join, finished → mark completed', (
    tester,
  ) async {
    final (api, _) = await openPortal(tester);
    await openTab(tester, Icons.calendar_today_outlined);
    expect(find.text('Upcoming sessions'.toUpperCase()), findsOneWidget);
    expect(key('join-u1'), findsOneWidget);
    expect(key('complete-u1'), findsNothing); // not over yet
    await tapKey(tester, 'complete-d1');
    expect(api.calls, contains('POST /api/v1/appointments/d1/complete'));
    expect(find.text('Marked as completed.'), findsOneWidget);
    await scrollToKey(tester, 'session-x1'); // earlier sessions
    expect(key('session-x1'), findsOneWidget);
  });

  group('students who share (rule 13)', () {
    testWidgets('list → levels by day, nothing else', (tester) async {
      final (api, _) = await openPortal(tester);
      await openTab(tester, Icons.people_alt_outlined);
      expect(key('students-help'), findsOneWidget);
      await tapKey(tester, 'student-u-1');
      expect(api.calls, contains('GET /api/v1/counselor/students/u-1/results'));
      // Latest = the NEWER attempt of today (high 69.75), not the older one.
      expect(
        find.descendant(of: key('student-latest'), matching: find.text('High')),
        findsOneWidget,
      );
      expect(find.text('High · 70'), findsOneWidget);
      expect(find.text('Moderate · 40'), findsNothing);
      expect(find.text('Moderate · 52'), findsOneWidget);
      expect(find.text('Low · 30'), findsOneWidget);
      // Only level and score: never the part scores (Q 72.5 etc.).
      expect(find.textContaining('72.5'), findsNothing);
      expect(
        find.text(
          'MindEase gives general support and is not a medical diagnosis.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('sharing withdrawn: the levels are gone at once', (
      tester,
    ) async {
      await openPortal(
        tester,
        path: '/counselor/student/u-1',
        api: counselorApi({
          'GET /api/v1/counselor/students/u-1/results': const ApiException(
            code: 'no_consent',
            message: 'x',
            statusCode: 404,
          ),
        }),
      );
      expect(key('student-not-sharing'), findsOneWidget);
    });

    testWidgets('nobody sharing: says so', (tester) async {
      await openPortal(
        tester,
        api: counselorApi({'GET /api/v1/counselor/students': <Object?>[]}),
      );
      await openTab(tester, Icons.people_alt_outlined);
      expect(find.text('No student is sharing with you yet.'), findsOneWidget);
    });
  });

  group('private notes (rule 15)', () {
    testWidgets('write a note for a student with a confirmed session', (
      tester,
    ) async {
      final (api, _) = await openPortal(tester);
      await openTab(tester, Icons.description_outlined);
      expect(
        find.text('Made-up note: talked about an exam timetable.'),
        findsOneWidget,
      );
      await tester.enterText(
        key('note-text'),
        '  Made-up: follow up next week ',
      );
      await tapKey(tester, 'note-save');
      expect(api.bodies['POST /api/v1/counselor/notes'], {
        'student_id': 'u-1',
        'body': 'Made-up: follow up next week',
      });
      expect(find.text('Note saved.'), findsOneWidget);
    });

    testWidgets('an empty note is not sent', (tester) async {
      final (api, _) = await openPortal(tester);
      await openTab(tester, Icons.description_outlined);
      await tapKey(tester, 'note-save');
      expect(api.calls, isNot(contains('POST /api/v1/counselor/notes')));
      expect(find.text('Please write the note first.'), findsOneWidget);
    });

    testWidgets('edit and delete my note', (tester) async {
      final (api, _) = await openPortal(tester);
      await openTab(tester, Icons.description_outlined);
      await tapKey(tester, 'note-edit-n1');
      expect(find.text('Edit note'.toUpperCase()), findsOneWidget);
      await tester.enterText(key('note-text'), 'Made-up: changed');
      await tapKey(tester, 'note-save');
      expect(api.bodies['PUT /api/v1/counselor/notes/n1'], {
        'body': 'Made-up: changed',
      });

      await tapKey(tester, 'note-delete-n1');
      await tester.tap(key('note-delete-confirm'));
      await tester.pumpAndSettle();
      expect(api.calls, contains('DELETE /api/v1/counselor/notes/n1'));
    });

    testWidgets('no accepted session yet: explains when notes open', (
      tester,
    ) async {
      await openPortal(
        tester,
        api: counselorApi({
          'GET /api/v1/appointments': [counselorSessions().first],
          'GET /api/v1/counselor/notes': <Object?>[],
        }),
      );
      await openTab(tester, Icons.description_outlined);
      expect(
        find.text('You can write notes after you accept a session.'),
        findsOneWidget,
      );
      expect(key('note-text'), findsNothing);
    });
  });

  testWidgets('profile: title, fee, verified; log out asks first', (
    tester,
  ) async {
    final (_, auth) = await openPortal(tester);
    await openTab(tester, Icons.person_outline);
    expect(find.text('Clinical Psychologist'), findsOneWidget);
    expect(find.text('Verified by MindEase'), findsOneWidget);
    expect(find.text('PKR 1500'), findsOneWidget);
    await tapKey(tester, 'logout');
    await tester.tap(key('logout-confirm'));
    await tester.pumpAndSettle();
    expect(auth.actions, ['signOut']);
  });

  testWidgets('notifications read as a counselor', (tester) async {
    await openPortal(
      tester,
      api: counselorApi({
        'GET /api/v1/notifications': [
          for (final (i, kind) in [
            'appointment_booked',
            'appointment_cancelled',
            'consent_given',
            'consent_withdrawn',
          ].indexed)
            {
              'id': 'n$i',
              'kind': kind,
              'data': <String, Object?>{},
              'is_read': false,
              'created_at': '2026-12-06T10:00:00Z',
            },
        ],
      }),
    );
    await tester.tap(key('notifications'));
    await tester.pumpAndSettle();
    expect(find.text('A student sent a new session request.'), findsOneWidget);
    expect(find.text('A student cancelled a session.'), findsOneWidget);
    expect(
      find.text('A student started sharing their stress levels with you.'),
      findsOneWidget,
    );
    expect(find.text('A student stopped sharing with you.'), findsOneWidget);
  });

  test(
    'dailyLevels keeps the newest attempt of each day, oldest day first',
    () {
      final points = dailyLevels([
        sharedResult(0, 69.75, 'high', createdAt: '2026-12-07T15:00:00Z'),
        sharedResult(0, 40, 'moderate', createdAt: '2026-12-07T09:00:00Z'),
        sharedResult(2, 30, 'low'),
      ]);
      expect(points.map((p) => p.level), [StressLevel.low, StressLevel.high]);
      expect(points.last.finalScore, 69.75);
    },
  );
}

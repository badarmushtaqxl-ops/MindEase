import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/l10n/day_key.dart';
import 'package:mindease/core/routing/app_paths.dart';

import 'support/app_harness.dart';
import 'support/demo_backend.dart';
import 'support/test_app.dart';

void main() {
  final todayPut = 'PUT /api/v1/habits/${dayKey(today())}';

  testWidgets('home shows the latest level, trend and today\'s habits', (
    tester,
  ) async {
    await pumpWholeApp(tester, path: AppPaths.home);
    expect(find.byKey(const ValueKey('home-checkin')), findsOneWidget);
    expect(find.byKey(const ValueKey('gauge-score')), findsOneWidget);
    expect(find.text('69.75'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Average: 60.38'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('6.5 h'), 200);
    expect(find.text('4200'), findsOneWidget);
    expect(
      find.text(
        'MindEase gives general support and is not a medical diagnosis.',
      ),
      findsNothing,
    ); // further down
  });

  testWidgets('the trend card switches to 30 days', (tester) async {
    final api = demoBackend();
    await pumpWholeApp(tester, path: AppPaths.home, api: api);
    await tester.tap(find.text('30d'));
    await tester.pumpAndSettle();
    expect(find.text('LAST 30 DAYS'), findsOneWidget);
    expect(find.text('Average: 49.42'), findsOneWidget);
  });

  testWidgets('no result yet: friendly empty texts, no zeros', (tester) async {
    final api = demoBackend({
      'GET /api/v1/trends?days=7': {'days': 7, 'points': [], 'average': null},
      'GET /api/v1/trends?days=30': {'days': 30, 'points': [], 'average': null},
      'GET /api/v1/habits?days=7': [],
    });
    await pumpWholeApp(tester, path: AppPaths.home, api: api);
    expect(find.textContaining('No result yet'), findsOneWidget);
    expect(find.textContaining('Your progress shows here'), findsOneWidget);
    expect(find.byKey(const ValueKey('gauge-score')), findsNothing);
  });

  testWidgets('"Start check-in" opens the check-in', (tester) async {
    await pumpWholeApp(tester, path: AppPaths.home);
    await tapKey(tester, 'home-start-checkin');
    expect(find.text("Today's check-in"), findsOneWidget);
  });

  testWidgets('bottom tabs: Habits shows the 7-day list', (tester) async {
    await pumpWholeApp(tester, path: AppPaths.home);
    await tester.tap(find.text('Habits').last);
    await tester.pumpAndSettle();
    expect(find.text('Your habits'), findsOneWidget);
    expect(find.text('LAST 7 DAYS'), findsWidgets);
    expect(find.textContaining('Screen: Skipped'), findsOneWidget);
  });

  testWidgets('the bell lists notifications and marks them read', (
    tester,
  ) async {
    final api = demoBackend();
    await pumpWholeApp(tester, path: AppPaths.home, api: api);
    await tester.tap(find.byKey(const ValueKey('notifications')));
    await tester.pumpAndSettle();
    expect(find.text('Your appointment is confirmed.'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(api.calls, contains('POST /api/v1/notifications/read-all'));
  });

  group('habit form', () {
    testWidgets('saves only what was entered; skipped = null', (tester) async {
      final api = demoBackend({'GET /api/v1/habits?days=7': []});
      await pumpWholeApp(
        tester,
        path: AppPaths.habitsLogThen('/result/a-1'),
        api: api,
      );
      await tester.enterText(find.byKey(const ValueKey('habit-screen-h')), '5');
      await tester.enterText(
        find.byKey(const ValueKey('habit-screen-m')),
        '15',
      );
      await tester.enterText(find.byKey(const ValueKey('habit-steps')), '4200');
      await tapKey(tester, 'habits-save');
      expect(api.bodies[todayPut], {
        'sleep_hours': null,
        'screen_hours': 5.25,
        'steps': 4200,
        'source': 'manual',
      });
    });

    testWidgets('refuses impossible sleep before calling the backend', (
      tester,
    ) async {
      final api = demoBackend({'GET /api/v1/habits?days=7': []});
      await pumpWholeApp(tester, path: AppPaths.habitsLog, api: api);
      await tester.enterText(find.byKey(const ValueKey('habit-sleep')), '30');
      await tapKey(tester, 'habits-save');
      expect(find.byKey(const ValueKey('habits-error')), findsOneWidget);
      expect(api.calls.where((c) => c.startsWith('PUT')), isEmpty);
    });

    testWidgets('screen minutes over 59 are refused', (tester) async {
      final api = demoBackend({'GET /api/v1/habits?days=7': []});
      await pumpWholeApp(tester, path: AppPaths.habitsLog, api: api);
      await tester.enterText(
        find.byKey(const ValueKey('habit-screen-m')),
        '75',
      );
      await tapKey(tester, 'habits-save');
      expect(find.textContaining('minutes 0–59'), findsOneWidget);
    });

    testWidgets('"Skip habits" saves nothing and goes on to the result', (
      tester,
    ) async {
      final api = demoBackend();
      final router = await pumpWholeApp(
        tester,
        path: AppPaths.habitsLogThen('/result/a-1'),
        api: api,
      );
      await tapKey(tester, 'habits-skip');
      expect(api.calls.where((c) => c.startsWith('PUT')), isEmpty);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/result/a-1',
      );
    });

    testWidgets('today\'s saved habits are filled in for editing', (
      tester,
    ) async {
      await pumpWholeApp(tester, path: AppPaths.habitsLog);
      final sleep = tester.widget<TextField>(
        find.byKey(const ValueKey('habit-sleep')),
      );
      expect(sleep.controller!.text, '6.5');
      final mins = tester.widget<TextField>(
        find.byKey(const ValueKey('habit-screen-m')),
      );
      expect(mins.controller!.text, '15');
    });

    testWidgets('a backend error is shown and the form is kept', (
      tester,
    ) async {
      final api = demoBackend({
        'GET /api/v1/habits?days=7': [],
        todayPut: const ApiException(code: 'network_error', message: 'x'),
      });
      await pumpWholeApp(tester, path: AppPaths.habitsLog, api: api);
      await tester.enterText(find.byKey(const ValueKey('habit-steps')), '10');
      await tapKey(tester, 'habits-save');
      expect(find.textContaining('Could not save'), findsOneWidget);
      expect(find.byKey(const ValueKey('habit-steps')), findsOneWidget);
    });
  });
}

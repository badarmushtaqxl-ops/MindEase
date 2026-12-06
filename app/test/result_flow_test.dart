import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/routing/app_paths.dart';
import 'package:mindease/features/checkin/checkin_routes.dart';
import 'package:mindease/features/checkin/data/checkin_api.dart';
import 'package:mindease/features/diary/data/diary_api.dart';

import 'checkin_screens_test.dart' show FakeCheckinApi;
import 'diary_screen_test.dart' show FakeDiaryApi;
import 'support/app_harness.dart';
import 'support/demo_backend.dart';
import 'support/test_app.dart';

void main() {
  const note = 'MindEase gives general support and is not a medical diagnosis.';

  testWidgets('combined result: score + level from the backend, parts, '
      'why, counselor after High, the note', (tester) async {
    final api = demoBackend();
    await pumpWholeApp(tester, path: AppPaths.result('a-1'), api: api);
    expect(api.calls, contains('POST /api/v1/checkins/a-1/result'));
    expect(find.text('69.75'), findsOneWidget);
    expect(find.text('High'), findsWidgets);
    expect(find.text('72.5 · 50%'), findsOneWidget);
    expect(find.text('64 · 30%'), findsOneWidget);
    expect(find.text('41.67 · 20%'), findsOneWidget);
    expect(api.calls, contains('GET /api/v1/results/r-1/explanation'));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('result-counselor')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Talk to a counselor'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(note),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('a saved Moderate result: no counselor card, skipped habits', (
    tester,
  ) async {
    final api = demoBackend();
    await pumpWholeApp(tester, path: AppPaths.savedResult('r-0'), api: api);
    expect(api.calls, contains('GET /api/v1/results/r-0'));
    expect(api.calls.where((c) => c.startsWith('POST')), isEmpty);
    expect(find.text('52'), findsOneWidget);
    expect(find.text('Moderate'), findsWidgets);
    expect(find.byKey(const ValueKey('part-h')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('part-h')),
        matching: find.text('Skipped'),
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text(note),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('result-counselor')), findsNothing);
  });

  testWidgets('High result: "Talk to a counselor" opens booking', (
    tester,
  ) async {
    final router = await pumpWholeApp(tester, path: AppPaths.result('a-1'));
    await tapKey(tester, 'result-book');
    expect(router.routerDelegate.currentConfiguration.uri.path, '/book');
  }, skip: true); // TEMP: the booking screen is ported in the next step

  testWidgets('the daily flow: questions → diary → habits → result', (
    tester,
  ) async {
    final api = demoBackend();
    final checkin = FakeCheckinApi(
      answers: {for (var i = 1; i <= 10; i++) 'Q$i': 3},
    );
    await pumpWholeApp(
      tester,
      path: CheckinRoutes.review,
      api: api,
      overrides: [
        checkinApiProvider.overrideWithValue(checkin),
        diaryApiProvider.overrideWithValue(FakeDiaryApi()),
      ],
    );
    await tapKey(tester, 'submit');
    // Diary (M2), optional.
    expect(find.byKey(const ValueKey('diary-text')), findsOneWidget);
    await tapKey(tester, 'diary-skip');
    // Habits (M3), optional.
    expect(find.byKey(const ValueKey('habit-card-sleep')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('habit-steps')), '4200');
    await tapKey(tester, 'habits-save');
    expect(
      api.calls.where((c) => c.startsWith('PUT /api/v1/habits/')),
      hasLength(1),
    );
    // Result: made by the backend AFTER the habits were saved.
    final put = api.calls.indexWhere(
      (c) => c.startsWith('PUT /api/v1/habits/'),
    );
    final post = api.calls.indexOf('POST /api/v1/checkins/a-1/result');
    expect(post, greaterThan(put));
    expect(find.text('69.75'), findsOneWidget);
    await tapKey(tester, 'result-done');
    expect(find.byKey(const ValueKey('home-checkin')), findsOneWidget);
  });
}

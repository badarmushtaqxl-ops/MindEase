import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/links.dart';
import 'package:mindease/core/routing/app_paths.dart';

import 'support/app_harness.dart';
import 'support/demo_backend.dart';
import 'support/test_app.dart';

void main() {
  testWidgets('library lists items; Favourites asks the backend', (
    tester,
  ) async {
    final api = demoBackend();
    await pumpWholeApp(tester, path: AppPaths.library, api: api);
    expect(find.text('Exam week plan'), findsOneWidget);
    expect(find.text('Rain sounds'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('filter-favourites')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('GET /api/v1/content?favourites=true'));
    expect(find.text('Exam week plan'), findsNothing);
    expect(find.text('Rain sounds'), findsOneWidget);
  });

  testWidgets('type filter and an empty list message', (tester) async {
    final api = demoBackend({'GET /api/v1/content?type=video': []});
    await pumpWholeApp(tester, path: AppPaths.library, api: api);
    await tester.ensureVisible(find.byKey(const ValueKey('filter-article')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filter-article')));
    await tester.pumpAndSettle();
    expect(find.text('Exam week plan'), findsOneWidget);
    expect(find.text('Rain sounds'), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('filter-video')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filter-video')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('library-empty')), findsOneWidget);
  });

  testWidgets('search waits for typing to stop, then asks once', (
    tester,
  ) async {
    final api = demoBackend({'GET /api/v1/content?q=rain': []});
    await pumpWholeApp(tester, path: AppPaths.library, api: api);
    await tester.enterText(find.byKey(const ValueKey('library-search')), 'ra');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
      find.byKey(const ValueKey('library-search')),
      'rain',
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(api.calls.where((c) => c.contains('q=')), [
      'GET /api/v1/content?q=rain',
    ]);
  });

  testWidgets('item texts follow the app language', (tester) async {
    await pumpWholeApp(tester, path: AppPaths.library, locale: romanLocale);
    expect(find.text('Roman: Exam week plan'), findsOneWidget);
  });

  testWidgets('detail: favourite, rating before/after, open link', (
    tester,
  ) async {
    final api = demoBackend();
    final opened = <String>[];
    await pumpWholeApp(
      tester,
      path: AppPaths.content('c2'),
      api: api,
      overrides: [
        linkOpenerProvider.overrideWithValue((url) async {
          opened.add(url);
          return true;
        }),
      ],
    );
    expect(find.textContaining('Step 1.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('content-favourite')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('PUT /api/v1/content/c2/favourite'));

    await tapKey(tester, 'content-open');
    expect(opened, ['https://example.org/plan']);

    // Save stays off until both ratings are given.
    await tester.ensureVisible(find.byKey(const ValueKey('rating-save')));
    final save = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey('rating-save')),
    );
    expect(save.onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('rating-before')));
    await tester.tap(find.byKey(const ValueKey('rating-after')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'rating-save');
    final body = api.bodies['POST /api/v1/content/c2/rating']! as Map;
    expect(body.keys, containsAll(['before', 'after']));
    expect(find.byKey(const ValueKey('rating-saved')), findsOneWidget);
  });

  testWidgets('an in-app item ("breathing-478") opens the breathing screen', (
    tester,
  ) async {
    await pumpWholeApp(tester, path: AppPaths.content('c1'));
    expect(find.textContaining('2.4 points calmer'), findsOneWidget);
    await tapKey(tester, 'content-start');
    expect(find.text('4-7-8 breathing'), findsWidgets);
    expect(find.byKey(const ValueKey('breath-circle')), findsOneWidget);
  });

  testWidgets('breathing: 4 s in, 7 s hold, 8 s out, then pause / finish', (
    tester,
  ) async {
    final api = demoBackend();
    await pumpWholeApp(tester, path: AppPaths.breathing, api: api);
    expect(find.text('Ready'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('breath-start')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Breathe in'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Hold'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('Breathe out'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('breath-pause')));
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('breath-start')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('breath-finish')));
    await tester.pumpAndSettle();
    expect(find.text('Well done'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('rating-before')));
    await tester.tap(find.byKey(const ValueKey('rating-before')));
    await tester.tap(find.byKey(const ValueKey('rating-after')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'rating-save');
    expect(api.calls, contains('POST /api/v1/breathing/rating'));
  });

  testWidgets('breathing stops by itself after 4 rounds', (tester) async {
    await pumpWholeApp(tester, path: AppPaths.breathing);
    await tester.tap(find.byKey(const ValueKey('breath-start')));
    for (var i = 0; i < 4 * 19; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.text('Well done'), findsOneWidget);
  });

  testWidgets('the result shows suggestions with the reason', (tester) async {
    await pumpWholeApp(tester, path: AppPaths.result('a-1'));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('suggested-content')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Suggested for you'.toUpperCase()), findsOneWidget);
    expect(find.textContaining('About Studies'), findsOneWidget);
    expect(find.textContaining('For your level'), findsOneWidget);
  });
}

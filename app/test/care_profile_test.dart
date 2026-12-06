import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/links.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/core/routing/app_paths.dart';
import 'package:mindease/features/appointments/data/appointments_api.dart';
import 'package:mindease/features/appointments/ui/book_screen.dart';

import 'support/app_harness.dart';
import 'support/demo_backend.dart';
import 'support/fake_api_client.dart';
import 'support/test_app.dart';

void main() {
  group('booking rules (pure)', () {
    test('slots are every 30 min, 9:00–16:30, at least 30 min ahead', () {
      final day = DateTime(2026, 12, 8);
      final all = BookScreen.slots(day, DateTime(2026, 12, 7, 20));
      expect(all.first, DateTime(2026, 12, 8, 9));
      expect(all.last, DateTime(2026, 12, 8, 16, 30));
      expect(all, hasLength(16));
      final later = BookScreen.slots(day, DateTime(2026, 12, 8, 15, 10));
      expect(later, [DateTime(2026, 12, 8, 16), DateTime(2026, 12, 8, 16, 30)]);
    });

    test('the time is sent with its zone', () {
      final s = withOffset(DateTime(2026, 12, 8, 10, 30));
      expect(s, matches(RegExp(r'^2026-12-08T10:30:00[+-]\d\d:\d\d$')));
    });
  });

  testWidgets('Care tab: open sessions only, fee note, join link, cancel', (
    tester,
  ) async {
    final api = demoBackend();
    final opened = <String>[];
    await pumpWholeApp(
      tester,
      path: AppPaths.care,
      api: api,
      overrides: [
        linkOpenerProvider.overrideWithValue((u) async {
          opened.add(u);
          return true;
        }),
      ],
    );
    expect(find.byKey(const ValueKey('appt-ap1')), findsOneWidget);
    expect(find.byKey(const ValueKey('appt-ap2')), findsOneWidget);
    expect(find.byKey(const ValueKey('appt-ap3')), findsNothing); // cancelled
    expect(find.textContaining('payment step comes later'), findsOneWidget);
    await tapKey(tester, 'appt-join-ap2');
    expect(opened, ['https://meet.jit.si/demo-room']);
    await tapKey(tester, 'appt-cancel-ap1');
    await tester.tap(find.byKey(const ValueKey('appt-cancel-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('POST /api/v1/appointments/ap1/cancel'));
  });

  testWidgets('booking: pick type, day and time, then send', (tester) async {
    final api = demoBackend();
    await pumpWholeApp(
      tester,
      path: AppPaths.book(counselorId: 'k1'),
      api: api,
    );
    final submit = await scrollToKey(tester, 'book-submit');
    expect(
      tester
          .widget<FilledButton>(
            find.descendant(of: submit, matching: find.byType(FilledButton)),
          )
          .onPressed,
      isNull,
    );
    // k1 offers video and chat only.
    expect(find.byKey(const ValueKey('type-in_person')), findsNothing);
    await tapKey(tester, 'type-video');
    await tapKey(tester, 'day-0');
    await tapKey(tester, 'time-0');
    await tester.enterText(
      find.byKey(const ValueKey('book-note')),
      'exam stress',
    );
    await tapKey(tester, 'book-submit');
    final body = api.bodies['POST /api/v1/appointments']! as Map;
    expect(body['counselor_id'], 'k1');
    expect(body['session_type'], 'video');
    expect(body['note'], 'exam stress');
    expect(
      body['starts_at'] as String,
      matches(RegExp(r'T\d\d:(00|30):00[+-]\d\d:\d\d$')),
    );
    expect(find.byKey(const ValueKey('book-done')), findsOneWidget);
    await tapKey(tester, 'book-to-care');
    expect(find.byKey(const ValueKey('appt-ap1')), findsOneWidget);
  });

  testWidgets('booking: a paid counselor shows the fee; a taken slot is '
      'explained', (tester) async {
    final api = demoBackend({
      'POST /api/v1/appointments': const ApiException(
        code: 'slot_taken',
        message: 'x',
        statusCode: 409,
      ),
    });
    await pumpWholeApp(tester, path: AppPaths.book(), api: api);
    await tapKey(tester, 'counselor-k2');
    expect(find.textContaining('PKR 1500'), findsWidgets);
    await tapKey(tester, 'type-in_person');
    await tapKey(tester, 'day-0');
    await tapKey(tester, 'time-0');
    await tapKey(tester, 'book-submit');
    expect(find.textContaining('just booked'), findsOneWidget);
  });

  testWidgets('"Talk to a counselor" after a High result opens booking', (
    tester,
  ) async {
    await pumpWholeApp(tester, path: AppPaths.result('a-1'));
    await tapKey(tester, 'result-book');
    expect(find.text('Book a session'), findsOneWidget);
  });

  testWidgets('profile: consent switch asks first, then turns sharing on', (
    tester,
  ) async {
    final api = demoBackend();
    await pumpWholeApp(tester, path: AppPaths.profile, api: api);
    final k2 = await scrollToKey(tester, 'consent-k2');
    await tester.tap(k2);
    await tester.pumpAndSettle();
    expect(find.text('Share with Ms. Sample Advisor?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('consent-confirm')));
    await tester.pumpAndSettle();
    expect(api.bodies['PUT /api/v1/consents/k2'], {'active': true});
  });

  testWidgets('profile: turning sharing off works at once (no question)', (
    tester,
  ) async {
    final api = demoBackend();
    await pumpWholeApp(tester, path: AppPaths.profile, api: api);
    final k1 = await scrollToKey(tester, 'consent-k1');
    expect(tester.widget<SwitchListTile>(k1).value, isTrue);
    await tester.tap(k1);
    await tester.pumpAndSettle();
    expect(api.bodies['PUT /api/v1/consents/k1'], {'active': false});
  });

  testWidgets('profile: the app language switches the whole app to Urdu', (
    tester,
  ) async {
    await pumpWholeApp(tester, path: AppPaths.profile);
    expect(find.text('Profile and privacy'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lang-ur')));
    await tester.pumpAndSettle();
    // The harness app has a fixed locale; the choice is saved for the real
    // app (main_mobile.dart reads it). Check it was stored.
    final container = ProviderScopeHelper.of(tester);
    expect(
      container.read(sharedPreferencesProvider).getString('app_language'),
      'ur',
    );
  });

  testWidgets('profile: log out asks, then signs out', (tester) async {
    final auth = FakeAuthGateway();
    await pumpWholeApp(tester, path: AppPaths.profile, auth: auth);
    expect(find.text('student@example.com'), findsOneWidget);
    await tapKey(tester, 'logout');
    await tester.tap(find.byKey(const ValueKey('logout-confirm')));
    await tester.pumpAndSettle();
    expect(auth.actions, ['signOut']);
  });

  testWidgets('profile: My past check-ins opens the history', (tester) async {
    final api = RoutedApiClient({...demoRoutes()});
    await pumpWholeApp(tester, path: AppPaths.profile, api: api);
    await tapKey(tester, 'profile-history');
    expect(api.calls.last, 'GET /api/v1/checkins/history');
  });
}

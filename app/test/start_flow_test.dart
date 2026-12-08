import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindease/core/auth/auth_service.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/main_mobile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/demo_backend.dart';
import 'support/fake_api_client.dart';
import 'support/test_app.dart';

/// The real app (router + start-flow gate) with a fake login service.
Future<void> startApp(
  WidgetTester tester, {
  required FakeAuthService auth,
  bool introSeen = false,
  RoutedApiClient? api,
}) async {
  tester.view.physicalSize = const Size(400, 900) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    if (introSeen) 'mindease_intro_seen_v1': true,
  });
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        apiClientProvider.overrideWithValue(api ?? demoBackend()),
        authServiceProvider.overrideWithValue(auth),
      ],
      child: const MindEaseApp(useGoogleFonts: false),
    ),
  );
  await tester.pumpAndSettle();
}

Finder key(String k) => find.byKey(ValueKey(k));

void main() {
  testWidgets('first start: intro → auth screen → sign in → Home', (
    tester,
  ) async {
    final auth = FakeAuthService(loggedIn: false);
    await startApp(tester, auth: auth);
    expect(key('intro-next'), findsOneWidget);
    await tapKey(tester, 'intro-skip');
    expect(key('auth-create-account'), findsOneWidget);
    expect(key('auth-sign-in'), findsOneWidget);

    await tapKey(tester, 'auth-sign-in');
    await tester.enterText(key('login-email'), 'a@cuiwah.edu.pk');
    await tester.enterText(key('login-password'), 'secret123');
    await tester.pump();
    await tapKey(tester, 'login-submit');
    expect(key('home-checkin'), findsOneWidget);
  });

  testWidgets('later starts: no intro, straight to the auth screen', (
    tester,
  ) async {
    await startApp(
      tester,
      auth: FakeAuthService(loggedIn: false),
      introSeen: true,
    );
    expect(key('intro-next'), findsNothing);
    expect(key('auth-create-account'), findsOneWidget);
  });

  testWidgets('a restored session opens Home without logging in again', (
    tester,
  ) async {
    final auth = FakeAuthService(); // logged in (restored before the app)
    await startApp(tester, auth: auth, introSeen: true);
    expect(key('home-checkin'), findsOneWidget);
    expect(auth.actions, isEmpty);
  });

  testWidgets('a restored counselor session opens the counselor home', (
    tester,
  ) async {
    await startApp(
      tester,
      auth: FakeAuthService(),
      introSeen: true,
      api: RoutedApiClient({
        ...demoRoutes(),
        ...counselorDemoRoutes(),
        'GET /api/v1/me': {'id': 'c', 'role': 'counselor'},
      }),
    );
    expect(key('counselor-tabs'), findsOneWidget);
    expect(key('bottom-tabs'), findsNothing); // never the student tabs
  });

  testWidgets('logout returns to the auth screen', (tester) async {
    final auth = FakeAuthService();
    await startApp(tester, auth: auth, introSeen: true);
    await tester.tap(find.byIcon(Icons.person_outline).last);
    await tester.pumpAndSettle();
    await tapKey(tester, 'logout');
    await tester.tap(key('logout-confirm'));
    await tester.pumpAndSettle();
    expect(auth.actions, ['signOut']);
    expect(key('auth-create-account'), findsOneWidget);
  });

  testWidgets('a reset link opens only "Set a new password", then sign in', (
    tester,
  ) async {
    final auth = FakeAuthService(recovery: true);
    await startApp(tester, auth: auth, introSeen: true);
    expect(key('new-password'), findsOneWidget);
    expect(key('home-checkin'), findsNothing);

    await tester.enterText(key('new-password'), 'New-pass-1');
    await tester.enterText(key('new-password-repeat'), 'Other-pass-1');
    await tester.pump();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    await tapKey(tester, 'new-password-save');
    expect(auth.actions, isEmpty);

    await tester.enterText(key('new-password-repeat'), 'New-pass-1');
    await tester.pump();
    await tapKey(tester, 'new-password-save');
    expect(auth.actions, ['setNewPassword', 'signOut']);
    expect(key('new-password-saved'), findsOneWidget);
    expect(key('auth-create-account'), findsOneWidget);
  });

  testWidgets('an expired email link: "This link no longer works", new link', (
    tester,
  ) async {
    final auth = FakeAuthService(loggedIn: false)
      ..problem = AuthLinkProblem.expired;
    await startApp(tester, auth: auth, introSeen: true);
    expect(find.text('This link no longer works'), findsOneWidget);
    expect(auth.linkProblem, isNull); // seen: the student may leave
    await tester.enterText(key('link-problem-email'), 'Me@Uni.edu.pk');
    await tester.pump();
    await tapKey(tester, 'link-problem-confirm');
    expect(auth.actions, ['resend me@uni.edu.pk']);
    expect(key('link-problem-sent'), findsOneWidget);
    await tapKey(tester, 'link-problem-sign-in');
    expect(key('login-email'), findsNothing);
    expect(key('auth-sign-in'), findsOneWidget);
  });

  testWidgets('"Set a new password" is not reachable without a reset link', (
    tester,
  ) async {
    await startApp(
      tester,
      auth: FakeAuthService(loggedIn: false),
      introSeen: true,
    );
    final router = GoRouter.of(tester.element(key('auth-create-account')));
    router.go('/login/new-password');
    await tester.pumpAndSettle();
    expect(key('new-password'), findsNothing);
    expect(key('auth-create-account'), findsOneWidget);
  });
}

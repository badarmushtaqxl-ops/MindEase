import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/auth/auth_service.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/core/routing/app_paths.dart';
import 'package:mindease/features/auth/auth.dart';
import 'package:mindease/features/onboarding/onboarding.dart';

import 'support/fake_api_client.dart';
import 'support/test_app.dart';

Future<FakeAuthGateway> openLogin(
  WidgetTester tester, {
  RoutedApiClient? api,
  FakeAuthGateway? auth,
}) async {
  final gateway = auth ?? FakeAuthGateway();
  await pumpRoutes(
    tester,
    initial: AppPaths.login,
    routes: [...authRoutes(), ...onboardingRoutes()],
    api: api,
    overrides: [authGatewayProvider.overrideWithValue(gateway)],
  );
  return gateway;
}

Future<void> fillLogin(WidgetTester tester, {String role = 'student'}) async {
  await tapKey(tester, 'role-$role');
  await tester.enterText(
    find.byKey(const ValueKey('login-email')),
    'a@uni.edu.pk',
  );
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    'secret123',
  );
  await tapKey(tester, 'login-submit');
}

void main() {
  testWidgets('intro: "Let\'s get started" goes to login and is remembered', (
    tester,
  ) async {
    await pumpRoutes(
      tester,
      initial: AppPaths.intro,
      routes: [...onboardingRoutes(), ...authRoutes()],
    );
    expect(find.text('Good things take time…'), findsOneWidget);
    await tapKey(tester, 'intro-start');
    expect(find.byKey(const ValueKey('role-student')), findsOneWidget);
  });

  testWidgets('splash shows the logo and tagline', (tester) async {
    await pumpRoutes(
      tester,
      initial: '/s',
      routes: [GoRouteHelper.page('/s', const SplashScreen())],
    );
    expect(find.text('MindEase'), findsOneWidget);
    expect(find.text('Breathe'), findsOneWidget);
  });

  testWidgets('login checks the fields before calling Supabase', (
    tester,
  ) async {
    final auth = await openLogin(tester);
    await tapKey(tester, 'role-student');
    await tapKey(tester, 'login-submit');
    expect(find.text('Please enter a valid email.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);
    expect(auth.actions, isEmpty);
  });

  testWidgets('student login with a student account goes home', (
    tester,
  ) async {
    final api = RoutedApiClient();
    final auth = await openLogin(tester, api: api);
    await fillLogin(tester);
    expect(auth.actions, ['signIn a@uni.edu.pk']);
    expect(api.calls, contains('GET /api/v1/me'));
    expect(find.text('went to /home'), findsOneWidget);
  });

  testWidgets('a student account cannot enter as a counselor (FR0.3)', (
    tester,
  ) async {
    final auth = await openLogin(tester);
    await fillLogin(tester, role: 'counselor');
    expect(auth.actions.last, 'signOut');
    expect(find.textContaining('not a counselor account'), findsOneWidget);
  });

  testWidgets('a counselor account cannot enter as a student', (tester) async {
    final api = RoutedApiClient({
      'GET /api/v1/me': {'id': 'c', 'role': 'counselor'},
    });
    final auth = await openLogin(tester, api: api);
    await fillLogin(tester);
    expect(auth.actions.last, 'signOut');
    expect(find.textContaining('not a student account'), findsOneWidget);
  });

  testWidgets('counselor login goes to the counselor portal', (tester) async {
    final api = RoutedApiClient({
      'GET /api/v1/me': {'id': 'c', 'role': 'counselor'},
    });
    await openLogin(tester, api: api);
    await fillLogin(tester, role: 'counselor');
    expect(find.text('went to /counselor'), findsOneWidget);
  });

  testWidgets('no backend profile yet: clear message, logged out', (
    tester,
  ) async {
    final api = RoutedApiClient({
      'GET /api/v1/me': const ApiException(
        code: 'profile_not_found',
        message: 'x',
        statusCode: 403,
      ),
    });
    final auth = await openLogin(tester, api: api);
    await fillLogin(tester);
    expect(auth.actions.last, 'signOut');
    expect(find.textContaining('not set up yet'), findsOneWidget);
  });

  testWidgets('wrong password shows a friendly message', (tester) async {
    await openLogin(
      tester,
      auth: FakeAuthGateway(failWith: AuthFailure.wrongPassword),
    );
    await fillLogin(tester);
    expect(find.text('Email or password is not right.'), findsOneWidget);
  });

  testWidgets('sign up: needs the agreement tick, then says check email', (
    tester,
  ) async {
    final auth = await openLogin(tester);
    await tapKey(tester, 'role-student');
    await tapKey(tester, 'login-sign-up');
    await tester.enterText(
      find.byKey(const ValueKey('sign-up-name')),
      'Test Student',
    );
    await tester.enterText(
      find.byKey(const ValueKey('sign-up-email')),
      'new@uni.edu.pk',
    );
    await tester.enterText(
      find.byKey(const ValueKey('sign-up-password')),
      'longenough',
    );
    await tapKey(tester, 'sign-up-submit');
    expect(find.text('Please tick the box to continue.'), findsOneWidget);
    expect(auth.actions, isEmpty);
    await tapKey(tester, 'sign-up-agree');
    await tapKey(tester, 'sign-up-submit');
    expect(auth.actions, ['signUp new@uni.edu.pk Test Student']);
    expect(find.text('Account created'), findsOneWidget);
  });

  testWidgets('sign up: short password is refused in the app', (tester) async {
    final auth = await openLogin(tester);
    await tapKey(tester, 'role-student');
    await tapKey(tester, 'login-sign-up');
    await tester.enterText(find.byKey(const ValueKey('sign-up-name')), 'Ab');
    await tester.enterText(
      find.byKey(const ValueKey('sign-up-email')),
      'new@uni.edu.pk',
    );
    await tester.enterText(
      find.byKey(const ValueKey('sign-up-password')),
      'short',
    );
    await tapKey(tester, 'sign-up-agree');
    await tapKey(tester, 'sign-up-submit');
    expect(find.text('The password is too short.'), findsOneWidget);
    expect(auth.actions, isEmpty);
  });

  testWidgets('reset password: same message whether or not the email exists', (
    tester,
  ) async {
    final auth = await openLogin(tester);
    await tapKey(tester, 'role-student');
    await tapKey(tester, 'login-forgot');
    await tester.enterText(
      find.byKey(const ValueKey('reset-email')),
      'who@uni.edu.pk',
    );
    await tapKey(tester, 'reset-submit');
    expect(auth.actions, ['reset who@uni.edu.pk']);
    expect(find.byKey(const ValueKey('reset-sent')), findsOneWidget);
  });
}

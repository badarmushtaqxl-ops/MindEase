import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/auth/auth_service.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/core/routing/app_paths.dart';
import 'package:mindease/features/auth/auth.dart';
import 'package:mindease/features/onboarding/onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_api_client.dart';
import 'support/test_app.dart';

Future<FakeAuthService> openLogin(
  WidgetTester tester, {
  RoutedApiClient? api,
  FakeAuthService? auth,
}) async {
  final service = auth ?? FakeAuthService(loggedIn: false);
  await pumpRoutes(
    tester,
    initial: AppPaths.login,
    routes: [...authRoutes(), ...onboardingRoutes()],
    api: api,
    overrides: [authServiceProvider.overrideWithValue(service)],
  );
  return service;
}

Future<void> fillLogin(WidgetTester tester) async {
  await tapKey(tester, 'auth-sign-in');
  await tester.enterText(
    find.byKey(const ValueKey('login-email')),
    'a@uni.edu.pk',
  );
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    'secret123',
  );
  await tester.pump();
  await tapKey(tester, 'login-submit');
}

/// Picks [label] from the dropdown with [key] (the menu opens on tap).
Future<void> pickFromDropdown(
  WidgetTester tester,
  String key,
  String label,
) async {
  await tapKey(tester, key);
  await tester.tap(find.text(label).hitTestable().last);
  await tester.pumpAndSettle();
}

Future<void> fillSignUp(
  WidgetTester tester, {
  String name = 'Test Student',
  String email = 'new@cuiwah.edu.pk',
  int? age = 20,
  String? department = 'Computer Science',
  String password = 'Long-enough1',
  String? confirm,
  bool agree = true,
  bool submit = true,
}) async {
  await tapKey(tester, 'auth-create-account');
  Future<void> type(String k, String v) async {
    await scrollToKey(tester, k);
    await tester.enterText(find.byKey(ValueKey(k)), v);
    await tester.pump();
  }

  await type('sign-up-name', name);
  await type('sign-up-email', email);
  if (age != null) await pickFromDropdown(tester, 'sign-up-age', '$age');
  if (department != null) {
    await pickFromDropdown(tester, 'sign-up-department', department);
  }
  await type('sign-up-password', password);
  await type('sign-up-confirm', confirm ?? password);
  if (agree) await tapKey(tester, 'sign-up-agree');
  if (submit) await tapKey(tester, 'sign-up-submit');
}

/// The main button is there but switched off (form not valid yet).
bool buttonEnabled(WidgetTester tester, String key) {
  final button = tester.widget<FilledButton>(
    find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(FilledButton),
    ),
  );
  return button.onPressed != null;
}

Future<void> fillCounselorSignUp(
  WidgetTester tester, {
  String name = 'Dr Test Counselor',
  String email = 'counselor@example.com',
  String title = 'Clinical Psychologist',
  String fee = '1500',
  String password = 'Long-enough1',
  String? confirm,
  bool agree = true,
}) async {
  await tapKey(tester, 'auth-counselor-sign-up');
  Future<void> type(String k, String v) async {
    await scrollToKey(tester, k);
    await tester.enterText(find.byKey(ValueKey(k)), v);
  }

  await type('c-sign-up-name', name);
  await type('c-sign-up-email', email);
  await type('c-sign-up-title', title);
  await type('c-sign-up-fee', fee);
  await type('c-sign-up-password', password);
  await type('c-sign-up-confirm', confirm ?? password);
  if (agree) await tapKey(tester, 'c-sign-up-agree');
  await tapKey(tester, 'c-sign-up-submit');
}

void main() {
  group('intro (first time only)', () {
    testWidgets('three pages with Next, then the auth screen; remembered', (
      tester,
    ) async {
      await pumpRoutes(
        tester,
        initial: AppPaths.intro,
        routes: [...onboardingRoutes(), ...authRoutes()],
        overrides: [
          authServiceProvider.overrideWithValue(
            FakeAuthService(loggedIn: false),
          ),
        ],
      );
      expect(find.text('Good things take time…'), findsOneWidget);
      expect(find.byKey(const ValueKey('intro-skip')), findsOneWidget);
      await tapKey(tester, 'intro-next');
      expect(find.text('Check in, in two minutes'), findsOneWidget);
      await tapKey(tester, 'intro-next');
      expect(find.text('See why, and get support'), findsOneWidget);
      expect(
        find.text(
          'MindEase gives general support and is not a medical diagnosis.',
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'intro-start');
      expect(find.byKey(const ValueKey('auth-create-account')), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('mindease_intro_seen_v1'), isTrue);
    });

    testWidgets('Skip goes straight to the auth screen', (tester) async {
      await pumpRoutes(
        tester,
        initial: AppPaths.intro,
        routes: [...onboardingRoutes(), ...authRoutes()],
        overrides: [
          authServiceProvider.overrideWithValue(
            FakeAuthService(loggedIn: false),
          ),
        ],
      );
      await tapKey(tester, 'intro-skip');
      expect(find.byKey(const ValueKey('auth-sign-in')), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('mindease_intro_seen_v1'), isTrue);
    });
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

  group('sign in', () {
    testWidgets('checks the fields before calling the login service', (
      tester,
    ) async {
      final auth = await openLogin(tester);
      await tapKey(tester, 'auth-sign-in');
      expect(buttonEnabled(tester, 'login-submit'), isFalse);
      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'me@gmail',
      );
      await tester.pump();
      expect(
        find.text('Please enter a valid email, like name@example.com.'),
        findsOneWidget,
      );
      await tapKey(tester, 'login-submit');
      expect(auth.actions, isEmpty);
    });

    testWidgets('the eye shows and hides the password', (tester) async {
      await openLogin(tester);
      await tapKey(tester, 'auth-sign-in');
      bool hidden() => tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const ValueKey('login-password')),
              matching: find.byType(EditableText),
            ),
          )
          .obscureText;
      expect(hidden(), isTrue);
      await tapKey(tester, 'login-password-eye');
      expect(hidden(), isFalse);
      await tapKey(tester, 'login-password-eye');
      expect(hidden(), isTrue);
    });

    testWidgets('email not confirmed: says so and offers Resend', (
      tester,
    ) async {
      final auth = await openLogin(
        tester,
        auth: FakeAuthService(
          loggedIn: false,
          failWith: AuthFailure.emailNotConfirmed,
        ),
      );
      await fillLogin(tester);
      expect(find.textContaining('not confirmed yet'), findsOneWidget);
      auth.failWith = null;
      await tapKey(tester, 'resend-email');
      expect(auth.actions.last, 'resend a@uni.edu.pk');
      expect(find.byKey(const ValueKey('login-note')), findsOneWidget);
      // 60 s cool-down before the next one.
      expect(find.text('Resend in 60 s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
      expect(find.text('Resend email'), findsOneWidget);
    });

    testWidgets('student: role check, then Home', (tester) async {
      final api = RoutedApiClient();
      final auth = await openLogin(tester, api: api);
      await fillLogin(tester);
      expect(auth.actions, ['signIn a@uni.edu.pk']);
      expect(api.calls, contains('GET /api/v1/me'));
      expect(find.text('went to /home'), findsOneWidget);
    });

    testWidgets('counselor: role check, then the counselor home', (
      tester,
    ) async {
      final api = RoutedApiClient({
        'GET /api/v1/me': {'id': 'c', 'role': 'counselor'},
      });
      await openLogin(tester, api: api);
      await fillLogin(tester);
      expect(find.text('went to /counselor'), findsOneWidget);
    });

    testWidgets('admin account: logged out again, use the website', (
      tester,
    ) async {
      final api = RoutedApiClient({
        'GET /api/v1/me': {'id': 'a', 'role': 'admin'},
      });
      final auth = await openLogin(tester, api: api);
      await fillLogin(tester);
      expect(auth.actions.last, 'signOut');
      expect(find.textContaining('admin website'), findsOneWidget);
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

    testWidgets('wrong password', (tester) async {
      await openLogin(
        tester,
        auth: FakeAuthService(
          loggedIn: false,
          failWith: AuthFailure.wrongPassword,
        ),
      );
      await fillLogin(tester);
      expect(
        find.text('The password is not right. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('went to /home'), findsNothing);
    });

    testWidgets('unknown email', (tester) async {
      await openLogin(
        tester,
        auth: FakeAuthService(
          loggedIn: false,
          failWith: AuthFailure.unknownEmail,
        ),
      );
      await fillLogin(tester);
      expect(find.textContaining('No account uses this email'), findsOneWidget);
    });

    testWidgets('"Continue as test student" only in dev builds', (
      tester,
    ) async {
      await openLogin(tester);
      await tapKey(tester, 'auth-sign-in');
      expect(find.byKey(const ValueKey('login-test-student')), findsNothing);
    });

    testWidgets('"Continue as test student" logs in and goes Home', (
      tester,
    ) async {
      final auth = await openLogin(
        tester,
        auth: FakeAuthService(loggedIn: false, testStudent: true),
      );
      await tapKey(tester, 'auth-sign-in');
      await tapKey(tester, 'login-test-student');
      expect(auth.actions, ['testStudent']);
      expect(find.text('went to /home'), findsOneWidget);
    });
  });

  group('create account', () {
    testWidgets('needs the consent tick: button stays off', (tester) async {
      final auth = await openLogin(tester);
      await fillSignUp(tester, agree: false);
      expect(buttonEnabled(tester, 'sign-up-submit'), isFalse);
      expect(find.byKey(const ValueKey('form-incomplete')), findsOneWidget);
      expect(auth.actions, isEmpty);
    });

    testWidgets('a new form: the button is off until every field is valid', (
      tester,
    ) async {
      await openLogin(tester);
      await tapKey(tester, 'auth-create-account');
      expect(buttonEnabled(tester, 'sign-up-submit'), isFalse);
      await openLogin(tester);
      await fillSignUp(tester, submit: false);
      expect(buttonEnabled(tester, 'sign-up-submit'), isTrue);
      expect(find.byKey(const ValueKey('form-incomplete')), findsNothing);
    });

    testWidgets('checks name, email and password under each field', (
      tester,
    ) async {
      final auth = await openLogin(tester);
      await fillSignUp(
        tester,
        name: ' ',
        email: 'me@gmail',
        password: 'short',
        confirm: 'short',
      );
      expect(
        find.text('Please enter your name using letters only.'),
        findsOneWidget,
      );
      expect(
        find.text('Please enter a valid email, like name@example.com.'),
        findsOneWidget,
      );
      expect(
        find.text('Weak password. Please meet all the rules below.'),
        findsOneWidget,
      );
      expect(auth.actions, isEmpty);
    });

    for (final name in ['Ali2', 'M. Ali', 'Abdul-Rehman', 'Ali@x', 'A']) {
      testWidgets('name "$name" is refused (letters only)', (tester) async {
        final auth = await openLogin(tester);
        await fillSignUp(tester, name: name);
        expect(
          find.text('Please enter your name using letters only.'),
          findsOneWidget,
        );
        expect(auth.actions, isEmpty);
      });
    }

    testWidgets('an Urdu name is fine; spaces are tidied', (tester) async {
      final auth = await openLogin(
        tester,
        auth: FakeAuthService(loggedIn: false, sessionOnSignUp: true),
      );
      await fillSignUp(tester, name: '  محمد   ریحان ');
      expect(auth.actions, ['signUp new@cuiwah.edu.pk محمد ریحان 20 cs']);
    });

    testWidgets('age and department must be chosen', (tester) async {
      final auth = await openLogin(tester);
      await fillSignUp(tester, age: null, department: null);
      expect(buttonEnabled(tester, 'sign-up-submit'), isFalse);
      expect(auth.actions, isEmpty);
    });

    testWidgets('the age list is 15 to 30 and departments are the list', (
      tester,
    ) async {
      await openLogin(tester);
      await tapKey(tester, 'auth-create-account');
      await tapKey(tester, 'sign-up-age');
      expect(find.text('15').last, findsOneWidget);
      expect(find.text('14'), findsNothing);
      await tester.tap(find.text('15').last);
      await tester.pumpAndSettle();
      await tapKey(tester, 'sign-up-department');
      for (final d in [
        'Computer Science',
        'Software Engineering',
        'Electrical and Computer Engineering',
      ]) {
        expect(find.text(d), findsWidgets);
      }
    });

    testWidgets('confirm password: "do not match" until it matches', (
      tester,
    ) async {
      final auth = await openLogin(tester);
      await fillSignUp(tester, confirm: 'Long-enough2', submit: false);
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(buttonEnabled(tester, 'sign-up-submit'), isFalse);
      await tester.enterText(
        find.byKey(const ValueKey('sign-up-confirm')),
        'Long-enough1',
      );
      await tester.pump();
      expect(find.text('Passwords do not match.'), findsNothing);
      expect(buttonEnabled(tester, 'sign-up-submit'), isTrue);
      expect(auth.actions, isEmpty);
    });

    testWidgets('a normal email is fine and is sent trimmed in lower case', (
      tester,
    ) async {
      final auth = await openLogin(
        tester,
        auth: FakeAuthService(loggedIn: false, sessionOnSignUp: true),
      );
      await fillSignUp(tester, email: '  Ayesha.K@GMail.com ');
      expect(auth.actions, ['signUp ayesha.k@gmail.com Test Student 20 cs']);
    });

    for (final (password, missing) in const [
      ('Sh0rt!', 'length'),
      ('nocapital-1', 'upper'),
      ('NOSMALL-1', 'lower'),
      ('No-number-here', 'digit'),
      ('NoSpecial123', 'special'),
    ]) {
      testWidgets('weak password "$password" ($missing missing) blocks it', (
        tester,
      ) async {
        final auth = await openLogin(tester);
        await fillSignUp(tester, password: password);
        expect(find.byKey(ValueKey('pw-missing-$missing')), findsOneWidget);
        expect(find.byKey(const ValueKey('pw-strength-weak')), findsOneWidget);
        expect(
          find.text('Weak password. Please meet all the rules below.'),
          findsOneWidget,
        );
        expect(auth.actions, isEmpty);
      });
    }

    testWidgets('the strength bar follows the typing', (tester) async {
      await openLogin(tester);
      await tapKey(tester, 'auth-create-account');
      final field = find.byKey(const ValueKey('sign-up-password'));
      await tester.enterText(field, 'abc');
      await tester.pump();
      expect(find.byKey(const ValueKey('pw-strength-weak')), findsOneWidget);
      expect(find.text('Password strength: Weak'), findsOneWidget);
      for (final r in ['length', 'upper', 'digit', 'special']) {
        expect(find.byKey(ValueKey('pw-missing-$r')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('pw-missing-lower')), findsNothing);
      await tester.enterText(field, 'Abcdef1!');
      await tester.pump();
      expect(find.text('Password strength: Medium'), findsOneWidget);
      expect(find.text('All rules met'), findsOneWidget);
      await tester.enterText(field, 'Abcdef1!long');
      await tester.pump();
      expect(find.text('Password strength: Strong'), findsOneWidget);
    });

    testWidgets('success: logged in at once, role check, Home', (tester) async {
      final api = RoutedApiClient();
      final auth = await openLogin(
        tester,
        api: api,
        auth: FakeAuthService(loggedIn: false, sessionOnSignUp: true),
      );
      await fillSignUp(tester);
      expect(auth.actions, ['signUp new@cuiwah.edu.pk Test Student 20 cs']);
      expect(api.calls, contains('GET /api/v1/me'));
      expect(find.text('went to /home'), findsOneWidget);
    });

    testWidgets('email confirmation needed: "Check your inbox" + Resend', (
      tester,
    ) async {
      final auth = await openLogin(tester);
      await fillSignUp(tester);
      expect(find.text('Check your inbox'), findsOneWidget);
      expect(find.textContaining('new@cuiwah.edu.pk'), findsOneWidget);
      // The sign-up email just went out: wait 60 s before sending another.
      expect(find.text('Resend in 60 s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Resend in 30 s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 31));
      await tapKey(tester, 'resend-email');
      expect(auth.actions.last, 'resend new@cuiwah.edu.pk');
      expect(find.byKey(const ValueKey('resent-note')), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
    });

    testWidgets('server refuses the details: clear message', (tester) async {
      await openLogin(
        tester,
        auth: FakeAuthService(
          loggedIn: false,
          failWith: AuthFailure.invalidDetails,
        ),
      );
      await fillSignUp(tester);
      expect(find.textContaining('Some details are not right'), findsOneWidget);
    });

    testWidgets('duplicate email', (tester) async {
      await openLogin(
        tester,
        auth: FakeAuthService(
          loggedIn: false,
          failWith: AuthFailure.emailTaken,
        ),
      );
      await fillSignUp(tester);
      expect(find.textContaining('already exists'), findsOneWidget);
      expect(find.text('went to /home'), findsNothing);
    });
  });

  testWidgets('reset password: same message whether or not the email exists', (
    tester,
  ) async {
    final auth = await openLogin(tester);
    await tapKey(tester, 'auth-sign-in');
    await tapKey(tester, 'login-forgot');
    await tester.enterText(
      find.byKey(const ValueKey('reset-email')),
      'who@uni.edu.pk',
    );
    await tester.pump();
    await tapKey(tester, 'reset-submit');
    expect(auth.actions, ['reset who@uni.edu.pk']);
    expect(find.byKey(const ValueKey('reset-sent')), findsOneWidget);
    // "Resend" waits 60 s.
    expect(find.text('Resend in 60 s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
  });

  group('counselor sign-up', () {
    testWidgets('weak password and bad email are blocked', (tester) async {
      final auth = await openLogin(tester);
      await fillCounselorSignUp(
        tester,
        email: 'sana@clinic',
        password: 'alllowercase1!',
      );
      expect(find.byKey(const ValueKey('pw-missing-upper')), findsOneWidget);
      expect(
        find.text('Weak password. Please meet all the rules below.'),
        findsOneWidget,
      );
      expect(
        find.text('Please enter a valid email, like name@example.com.'),
        findsOneWidget,
      );
      expect(auth.actions, isEmpty);
    });

    testWidgets('email is sent trimmed in lower case', (tester) async {
      final auth = await openLogin(
        tester,
        auth: FakeAuthService(loggedIn: false, sessionOnSignUp: true),
      );
      await fillCounselorSignUp(tester, email: ' Sana.Malik@GMAIL.com ');
      expect(
        auth.actions.first,
        startsWith('signUpCounselor sana.malik@gmail.com'),
      );
    });

    testWidgets('success: logged in, role check, counselor portal', (
      tester,
    ) async {
      final api = RoutedApiClient({
        'GET /api/v1/me': {'id': 'c', 'role': 'counselor'},
      });
      final auth = await openLogin(
        tester,
        api: api,
        auth: FakeAuthService(loggedIn: false, sessionOnSignUp: true),
      );
      await fillCounselorSignUp(tester);
      expect(auth.actions, [
        'signUpCounselor counselor@example.com Dr Test Counselor '
            'Clinical Psychologist 1500',
      ]);
      expect(find.text('went to /counselor'), findsOneWidget);
    });

    testWidgets('checks title, fee and the consent tick', (tester) async {
      final auth = await openLogin(tester);
      await fillCounselorSignUp(tester, title: ' ', fee: '');
      expect(
        find.text('Please enter your qualification or title.'),
        findsOneWidget,
      );
      expect(find.text('Enter a fee from 0 to 100000.'), findsOneWidget);
      expect(auth.actions, isEmpty);
    });

    testWidgets('a fee above 100000 is refused', (tester) async {
      final auth = await openLogin(tester);
      await fillCounselorSignUp(tester, fee: '200000');
      expect(find.text('Enter a fee from 0 to 100000.'), findsOneWidget);
      expect(auth.actions, isEmpty);
    });

    testWidgets('no consent tick: not sent', (tester) async {
      final auth = await openLogin(tester);
      await fillCounselorSignUp(tester, agree: false);
      expect(auth.actions, isEmpty);
      expect(find.byKey(const ValueKey('form-incomplete')), findsOneWidget);
    });

    testWidgets('name with digits and different passwords are blocked', (
      tester,
    ) async {
      final auth = await openLogin(tester);
      await fillCounselorSignUp(
        tester,
        name: 'Dr 2',
        confirm: 'Something-else1',
      );
      expect(
        find.text('Please enter your name using letters only.'),
        findsOneWidget,
      );
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(auth.actions, isEmpty);
    });

    testWidgets('email confirmation needed: "Check your inbox"', (
      tester,
    ) async {
      await openLogin(tester);
      await fillCounselorSignUp(tester);
      expect(find.text('Check your inbox'), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
    });

    testWidgets('not possible with this login provider: says so', (
      tester,
    ) async {
      await openLogin(
        tester,
        auth: FakeAuthService(
          loggedIn: false,
          failWith: AuthFailure.notAvailable,
        ),
      );
      await fillCounselorSignUp(tester);
      expect(find.text('This is not available yet.'), findsOneWidget);
    });
  });
}

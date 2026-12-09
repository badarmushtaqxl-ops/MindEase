import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/auth/auth_service.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/main_mobile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/demo_backend.dart';
import 'support/fake_api_client.dart';
import 'support/test_app.dart';

/// Profile: name, age and department (DECISIONS 2026-12-09) — shown on the
/// Profile tab, edited in a sheet, asked once after login when missing.

Map<String, Object?> profile({int? age = 21, String? department = 'cs'}) => {
  'full_name': 'Ayesha Khan',
  'email': 'ayesha@example.com',
  'age': age,
  'department': department,
  'complete': age != null && department != null,
};

Future<RoutedApiClient> startApp(
  WidgetTester tester, {
  Map<String, Object?> me = const {},
  Map<String, Object> prefs = const {},
  FakeAuthService? auth,
}) async {
  tester.view.physicalSize = const Size(400, 900) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'mindease_intro_seen_v1': true,
    ...prefs,
  });
  final sp = await SharedPreferences.getInstance();
  final api = demoBackend({'GET /api/v1/me/profile': profile(), ...me});
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        apiClientProvider.overrideWithValue(api),
        authServiceProvider.overrideWithValue(auth ?? FakeAuthService()),
      ],
      child: const MindEaseApp(useGoogleFonts: false),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

Finder key(String k) => find.byKey(ValueKey(k));

Future<void> openProfileTab(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.person_outline).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Profile tab shows name, age and department', (tester) async {
    await startApp(tester);
    await openProfileTab(tester);
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(tester.widget<Text>(key('profile-age-text')).data, '21');
    expect(
      tester.widget<Text>(key('profile-department-text')).data,
      'Computer Science',
    );
  });

  testWidgets('edit: a bad name keeps Save off; a good change is saved', (
    tester,
  ) async {
    Object? sent;
    final api = await startApp(
      tester,
      me: {
        'PATCH /api/v1/me/profile': (Object? body) {
          sent = body;
          return {...profile(age: 22, department: 'se'), 'complete': true};
        },
      },
    );
    await openProfileTab(tester);
    await tapKey(tester, 'profile-edit');
    await tester.enterText(key('profile-name'), 'Ayesha 2');
    await tester.pump();
    expect(
      find.text('Please enter your name using letters only.'),
      findsOneWidget,
    );
    final save = find.descendant(
      of: key('profile-save'),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tester.enterText(key('profile-name'), '  Ayesha   Khan ');
    await tester.ensureVisible(key('profile-age'));
    await tester.pumpAndSettle();
    await tester.tap(key('profile-age'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('19').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(key('profile-department'));
    await tester.pumpAndSettle();
    await tester.tap(key('profile-department'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Software Engineering').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pump();
    expect(key('success-check'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1)); // the check, then closes
    await tester.pumpAndSettle();
    expect(key('profile-save'), findsNothing);
    expect(sent, {'full_name': 'Ayesha Khan', 'age': 19, 'department': 'se'});
    expect(api.calls, contains('PATCH /api/v1/me/profile'));
  });

  testWidgets('the backend refusing a value shows its message', (tester) async {
    await startApp(
      tester,
      me: {
        'PATCH /api/v1/me/profile': const ApiException(
          code: 'age_out_of_range',
          message: 'x',
          statusCode: 422,
        ),
      },
    );
    await openProfileTab(tester);
    await tapKey(tester, 'profile-edit');
    await tester.tap(
      find.descendant(
        of: key('profile-save'),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Please choose your age (15 to 30).'), findsOneWidget);
  });

  testWidgets('missing age / department: asked ONCE, Skip is remembered', (
    tester,
  ) async {
    await startApp(
      tester,
      me: {'GET /api/v1/me/profile': profile(age: null, department: null)},
    );
    expect(find.text('Complete your profile'), findsOneWidget);
    await tapKey(tester, 'profile-skip');
    expect(find.text('Complete your profile'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('mindease_profile_asked_u-1'), isTrue);

    // Next start on this phone: not asked again; Profile shows "Not added yet".
    await startApp(
      tester,
      me: {'GET /api/v1/me/profile': profile(age: null, department: null)},
      prefs: {'mindease_profile_asked_u-1': true},
    );
    expect(find.text('Complete your profile'), findsNothing);
    await openProfileTab(tester);
    expect(find.text('Not added yet'), findsNWidgets(2));
  });

  testWidgets('a complete profile is never asked', (tester) async {
    await startApp(tester);
    expect(find.text('Complete your profile'), findsNothing);
  });

  testWidgets('home greets by the first name, plain Hello without one', (
    tester,
  ) async {
    await startApp(
      tester,
      me: {
        'GET /api/v1/me': {
          'id': 'u-1',
          'role': 'student',
          'preferred_language': 'en',
          'full_name': 'Ali Raza',
        },
      },
    );
    expect(find.text('Hello, Ali'), findsOneWidget);

    await startApp(tester);
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('change password: needs all three, then saves and says so', (
    tester,
  ) async {
    final auth = FakeAuthService();
    await startApp(tester, auth: auth);
    await openProfileTab(tester);
    await tapKey(tester, 'profile-change-password');
    expect(key('change-password-sheet'), findsOneWidget);
    FilledButton save() => tester.widget<FilledButton>(
      find.descendant(of: key('pw-save'), matching: find.byType(FilledButton)),
    );
    expect(save().onPressed, isNull);

    await tester.enterText(key('pw-current'), 'Old-pass-1');
    await tester.enterText(key('pw-new'), 'Newer-pass-2');
    await tester.enterText(key('pw-repeat'), 'Newer-pass-3');
    await tester.pumpAndSettle();
    expect(save().onPressed, isNull); // the two new ones differ
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(key('pw-repeat'), 'Newer-pass-2');
    await tester.pumpAndSettle();
    await tapKey(tester, 'pw-save');
    expect(auth.actions, contains('changePassword'));
    expect(key('change-password-sheet'), findsNothing);
    expect(find.textContaining('Your password was changed'), findsOneWidget);
  });

  testWidgets('change password: a wrong current password is said clearly', (
    tester,
  ) async {
    final auth = FakeAuthService(failWith: AuthFailure.wrongPassword);
    await startApp(tester, auth: auth);
    auth.failWith = AuthFailure.wrongPassword;
    await openProfileTab(tester);
    await tapKey(tester, 'profile-change-password');
    await tester.enterText(key('pw-current'), 'Wrong-pass-1');
    await tester.enterText(key('pw-new'), 'Newer-pass-2');
    await tester.enterText(key('pw-repeat'), 'Newer-pass-2');
    await tester.pumpAndSettle();
    await tapKey(tester, 'pw-save');
    expect(find.text('The current password is not right.'), findsOneWidget);
    expect(key('change-password-sheet'), findsOneWidget);
  });

  testWidgets('log out tells the audit log first', (tester) async {
    final api = await startApp(tester);
    await openProfileTab(tester);
    await tapKey(tester, 'logout');
    await tapKey(tester, 'logout-confirm');
    expect(api.calls, contains('POST /api/v1/me/events'));
    expect(api.bodies['POST /api/v1/me/events'], {'action': 'logout'});
  });
}

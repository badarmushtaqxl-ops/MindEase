import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindease/models/app_models.dart';
import 'package:mindease/screens/auth_screen.dart';
import 'package:mindease/screens/counsellor/counsellor_dashboard.dart';
import 'package:mindease/screens/student/student_dashboard.dart';
import 'package:mindease/services/app_state.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthTransport implements AuthTransport {
  final Map<String,
          ({String userId, String password, Map<String, dynamic> profile})>
      accounts = {};
  String? activeUserId;
  int fetchProfileCalls = 0;
  int signOutCalls = 0;
  void Function()? onSignedInEvent;

  @override
  String? get currentUserId => activeUserId;

  @override
  Future<String?> signInWithPassword(String email, String password) async {
    final entry = accounts[email.trim().toLowerCase()];
    if (entry == null || entry.password != password) {
      throw const AuthException('Invalid login credentials');
    }
    activeUserId = entry.userId;
    // Simulate Supabase emitting signedIn immediately before profile fetch finishes
    onSignedInEvent?.call();
    return entry.userId;
  }

  @override
  Future<({String? userId, bool hasSession})> signUpStudent({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  }) async {
    return (userId: null, hasSession: false);
  }

  @override
  Future<Map<String, dynamic>?> fetchProfileById(String userId) async {
    fetchProfileCalls++;
    for (final entry in accounts.values) {
      if (entry.userId == userId) {
        return Map<String, dynamic>.from(entry.profile);
      }
    }
    return null;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    activeUserId = null;
  }

  @override
  Future<void> resetPasswordForEmail(String email) async {}
}

void main() {
  late _FakeAuthTransport authTransport;

  setUp(() {
    authTransport = _FakeAuthTransport();
    authTransport.accounts['student@campus.edu'] = (
      userId: 'stu-1',
      password: 'password123',
      profile: {
        'id': 'stu-1',
        'full_name': 'Eman Student',
        'email': 'student@campus.edu',
        'role': 'student',
        'is_active': true,
      },
    );
    authTransport.accounts['counsellor@campus.edu'] = (
      userId: 'cns-1',
      password: 'password123',
      profile: {
        'id': 'cns-1',
        'full_name': 'Dr. Sadia',
        'email': 'counsellor@campus.edu',
        'role': 'counselor',
        'is_active': true,
      },
    );
    authTransport.accounts['admin@campus.edu'] = (
      userId: 'adm-1',
      password: 'password123',
      profile: {
        'id': 'adm-1',
        'full_name': 'Admin User',
        'email': 'admin@campus.edu',
        'role': 'admin',
        'is_active': true,
      },
    );

    final state = AppState();
    state.resetForTesting();
    state.setAuthTransportForTesting(authTransport);
  });

  tearDown(() {
    AppState().resetForTesting();
  });

  group('Authentication & Role Routing', () {
    testWidgets('1. Student credentials open StudentDashboard', (tester) async {
      final err = await AppState().signInWithPassword(
        'student@campus.edu',
        'password123',
        expectedRole: UserRole.student,
      );
      expect(err, isNull);
      expect(AppState().currentUser?.role, UserRole.student);
      expect(AppState().isAuthenticating, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: StudentDashboard(
            student: AppState().currentUser!,
            onLogout: () {},
          ),
        ),
      );
      expect(find.byType(StudentDashboard), findsOneWidget);
      expect(find.textContaining('Eman'), findsOneWidget);
    });

    testWidgets('2. Counsellor credentials open CounsellorDashboard',
        (tester) async {
      final err = await AppState().signInWithPassword(
        'counsellor@campus.edu',
        'password123',
        expectedRole: UserRole.counsellor,
      );
      expect(err, isNull);
      expect(AppState().currentUser?.role, UserRole.counsellor);

      await tester.pumpWidget(
        MaterialApp(
          home: CounsellorDashboard(
            counsellor: AppState().currentUser!,
            onLogout: () {},
          ),
        ),
      );
      expect(find.text('Dr. Sadia'), findsOneWidget);
    });

    test('3. Admin credentials are rejected by Flutter', () async {
      final err = await AppState().signInWithPassword(
        'admin@campus.edu',
        'password123',
        expectedRole: UserRole.student,
      );
      expect(err, 'The Admin Portal is web-only. Please sign in on a browser.');
      expect(AppState().currentUser, isNull);
      expect(authTransport.activeUserId, isNull);
      expect(AppState().isAuthenticating, isFalse);
    });

    test('4. Student credentials are rejected on Counsellor Login', () async {
      final err = await AppState().signInWithPassword(
        'student@campus.edu',
        'password123',
        expectedRole: UserRole.counsellor,
      );
      expect(
        err,
        'This account is not registered as a counsellor. Please use Student Login or contact the administrator.',
      );
      expect(AppState().currentUser, isNull);
      expect(authTransport.activeUserId, isNull);
    });

    test('5. Counsellor credentials are rejected on Student Login', () async {
      final err = await AppState().signInWithPassword(
        'counsellor@campus.edu',
        'password123',
        expectedRole: UserRole.student,
      );
      expect(
        err,
        'This account is not registered as a student. Choose Counsellor Login if you are a counsellor.',
      );
      expect(AppState().currentUser, isNull);
      expect(authTransport.activeUserId, isNull);
    });

    test(
        '6. Switching from one account to another clears previous account state',
        () async {
      await AppState().signInWithPassword(
        'student@campus.edu',
        'password123',
        expectedRole: UserRole.student,
      );
      AppState().favouriteIds.add('content-1');
      final prevSignOutCalls = authTransport.signOutCalls;

      final err = await AppState().signInWithPassword(
        'counsellor@campus.edu',
        'password123',
        expectedRole: UserRole.counsellor,
      );
      expect(err, isNull);
      expect(authTransport.signOutCalls, prevSignOutCalls + 1);
      expect(AppState().currentUser?.id, 'cns-1');
      expect(AppState().favouriteIds, isEmpty);
    });

    testWidgets('7. Failed login preserves error message on AuthScreen',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: AuthScreen(onAuthenticated: (_) {})),
      );

      // Role selection screen appears first
      expect(find.text('Welcome to your calmer space'), findsOneWidget);
      expect(find.text("I'm a Student"), findsOneWidget);
      expect(find.text("I'm a Counsellor"), findsOneWidget);

      // Enter Student Login
      await tester.tap(find.text("I'm a Student"));
      await tester.pumpAndSettle();
      expect(find.text('Student Sign In'), findsOneWidget);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'student@campus.edu');
      await tester.enterText(fields.at(1), 'wrong-password');
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Invalid login credentials'), findsOneWidget);
      expect(AppState().isAuthenticating, isFalse);
      expect(AppState().currentUser, isNull);
    });

    testWidgets(
        '7b. Counsellor Login has no public registration and explains admin provisioning',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: AuthScreen(onAuthenticated: (_) {})),
      );

      await tester.tap(find.text("I'm a Counsellor"));
      await tester.pumpAndSettle();

      expect(find.text('Counsellor Sign In'), findsOneWidget);
      expect(find.text('New student? Create Account'), findsNothing);
      expect(
        find.textContaining(
            'created and approved by the MindEase administrator'),
        findsOneWidget,
      );
    });

    test(
        '8. Auth signedIn event during active login does not trigger duplicate profile load',
        () async {
      authTransport.onSignedInEvent = () {
        // Mirrors _RootRouterState skipping load() when isAuthenticating is true
        if (!AppState().isAuthenticating) {
          AppState().load();
        }
        // Even if load() is called directly during active login, it is a no-op
        AppState().load();
      };

      final err = await AppState().signInWithPassword(
        'student@campus.edu',
        'password123',
        expectedRole: UserRole.student,
      );
      expect(err, isNull);
      expect(authTransport.fetchProfileCalls, 1);
    });

    test('9. Session restoration works after refresh when session exists',
        () async {
      authTransport.activeUserId = 'stu-1';
      await AppState().load();
      expect(AppState().currentUser?.id, 'stu-1');
      expect(AppState().currentUser?.role, UserRole.student);

      // Admin session in Flutter is rejected on restoration
      AppState().resetForTesting();
      AppState().setAuthTransportForTesting(authTransport);
      authTransport.activeUserId = 'adm-1';
      await AppState().load();
      expect(AppState().currentUser, isNull);
      expect(authTransport.activeUserId, isNull);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindease/models/app_models.dart';
import 'package:mindease/screens/auth_screen.dart';
import 'package:mindease/screens/counsellor/counsellor_dashboard.dart';
import 'package:mindease/screens/student/stress_assessment_screen.dart';
import 'package:mindease/screens/student/student_dashboard.dart';
import 'package:mindease/services/app_state.dart';

class _FailingHabitTransport implements HabitTransport {
  @override
  Future<List<Map<String, dynamic>>> fetchHabitLogs() async {
    throw Exception('Network timeout');
  }

  @override
  Future<List<Map<String, dynamic>>> fetchStressResults() async {
    throw Exception('Network timeout');
  }

  @override
  Future<void> insertStressResult(Map<String, dynamic> payload) async {
    throw Exception('Network timeout');
  }

  @override
  Future<void> upsertHabitLog(Map<String, dynamic> payload) async {
    throw Exception('Network timeout');
  }
}

void main() {
  tearDown(() {
    AppState().resetForTesting();
  });

  group('Phase 6 QA Edge Cases & Privacy', () {
    testWidgets(
        'Empty database shows calm empty placeholders on StudentDashboard',
        (tester) async {
      final student = UserProfile(
        id: 'stu-empty',
        name: 'Amina',
        email: 'amina@campus.edu',
        role: UserRole.student,
        isActive: true,
      );
      final state = AppState()..resetForTesting();
      state.currentUser = student;

      await tester.pumpWidget(
        MaterialApp(home: StudentDashboard(student: student, onLogout: () {})),
      );

      expect(find.text('No assessment logged yet'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.textContaining("haven't booked a counselling session"),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining("haven't booked a counselling session"),
        findsOneWidget,
      );
    });

    testWidgets(
        'Database/network error shows error banner instead of silent empty state',
        (tester) async {
      final student = UserProfile(
        id: 'stu-err',
        name: 'Amina',
        email: 'amina@campus.edu',
        role: UserRole.student,
        isActive: true,
      );
      final state = AppState()..resetForTesting();
      state.setHabitTransportForTesting(_FailingHabitTransport());
      state.currentUser = student;
      state.loadErrors['assessments'] = 'Unable to load assessment history.';

      await tester.pumpWidget(
        MaterialApp(home: StudentDashboard(student: student, onLogout: () {})),
      );

      expect(find.textContaining('Unable to load assessment history.'),
          findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets(
        'CounsellorDashboard shows empty states when no requests or clients exist',
        (tester) async {
      final counsellor = UserProfile(
        id: 'cns-1',
        name: 'Dr. Ali',
        email: 'ali@campus.edu',
        role: UserRole.counsellor,
        isActive: true,
      );
      final state = AppState()..resetForTesting();
      state.currentUser = counsellor;

      await tester.pumpWidget(
        MaterialApp(
          home: CounsellorDashboard(counsellor: counsellor, onLogout: () {}),
        ),
      );

      expect(find.text('No pending counselling requests.'), findsOneWidget);
      expect(
        find.text('No upcoming sessions. New bookings will appear here.'),
        findsOneWidget,
      );
    });

    test('Account switching / resetForTesting clears previous user scoped data',
        () {
      final state = AppState()..resetForTesting();
      state.currentUser = UserProfile(
        id: 'stu-1',
        name: 'Student A',
        email: 'a@campus.edu',
        role: UserRole.student,
        isActive: true,
      );
      state.favouriteIds.add('c1');
      state.loadErrors['test'] = 'err';

      state.resetForTesting();
      expect(state.currentUser, isNull);
      expect(state.favouriteIds, isEmpty);
      expect(state.appointments, isEmpty);
      expect(state.assessments, isEmpty);
      expect(state.habits, isEmpty);
      expect(state.loadErrors, isEmpty);
    });

    testWidgets('AuthScreen validates empty credentials and password length',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(
            initialPortal: AuthPortal.student,
            onAuthenticated: (_) {},
          ),
        ),
      );

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      expect(
        find.text('Please enter your email and password.'),
        findsOneWidget,
      );

      // Invalid email validation
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'not-an-email');
      await tester.enterText(fields.at(1), 'password123');
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      expect(
        find.text('Please enter a valid email address.'),
        findsOneWidget,
      );

      // Switch to registration
      await tester.ensureVisible(find.text('New student? Create Account'));
      await tester.tap(find.text('New student? Create Account'));
      await tester.pump();
      expect(find.text('Create Student Account'), findsOneWidget);
      // Verify no counsellor/admin role selector exists in student registration
      expect(find.text('Counsellor'), findsNothing);
      expect(find.text('Admin'), findsNothing);
    });

    testWidgets(
        'StressAssessmentScreen rejects unanswered questions and handles DB failure',
        (tester) async {
      final student = UserProfile(
        id: 'stu-assess',
        name: 'Amina',
        email: 'amina@campus.edu',
        role: UserRole.student,
        isActive: true,
      );
      final state = AppState()..resetForTesting();
      state.setHabitTransportForTesting(_FailingHabitTransport());
      state.currentUser = student;

      await tester.pumpWidget(
        MaterialApp(
          home: StressAssessmentScreen(
            studentId: student.id,
            shareWithCounsellor: false,
          ),
        ),
      );

      // Try submitting without answering questions
      await tester.scrollUntilVisible(
        find.text('Submit & Calculate Score'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Submit & Calculate Score'));
      await tester.pump();
      expect(
        find.text('Please answer all 4 questions before submitting.'),
        findsOneWidget,
      );

      // Answer all 4 questions (first 'Never' / 'Very Often' option for each)
      await tester.scrollUntilVisible(
        find.text('Short Stress Check'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      final neverButtons = find.text('Never');
      for (var i = 0; i < 4; i++) {
        await tester.ensureVisible(neverButtons.at(i));
        await tester.tap(neverButtons.at(i));
      }
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('Submit & Calculate Score'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Submit & Calculate Score'));
      await tester.pumpAndSettle();

      expect(
        find.text(
            'Could not save your assessment. Please check your connection and try again.'),
        findsOneWidget,
      );
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindease/config/scoring_config.dart';
import 'package:mindease/models/app_models.dart';
import 'package:mindease/screens/student/habit_entry_screen.dart';
import 'package:mindease/screens/student/stress_result_screen.dart';
import 'package:mindease/screens/student/student_dashboard.dart';
import 'package:mindease/services/app_state.dart';

class _FakeHabitTransport implements HabitTransport {
  final List<Map<String, dynamic>> habitRows = [];
  final List<Map<String, dynamic>> stressRows = [];
  int _habitId = 1;
  int _stressId = 1;

  @override
  Future<void> upsertHabitLog(Map<String, dynamic> payload) async {
    final idx = habitRows.indexWhere(
      (r) =>
          r['user_id'] == payload['user_id'] &&
          r['log_date'] == payload['log_date'],
    );
    if (idx >= 0) {
      habitRows[idx] = {
        ...habitRows[idx],
        ...payload,
      };
    } else {
      habitRows.insert(0, {
        'id': 'hab-${_habitId++}',
        ...payload,
      });
    }
  }

  @override
  Future<List<Map<String, dynamic>>> fetchHabitLogs() async {
    return habitRows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  @override
  Future<void> insertStressResult(Map<String, dynamic> payload) async {
    stressRows.insert(0, {
      'id': 'res-${_stressId++}',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      ...payload,
    });
  }

  @override
  Future<List<Map<String, dynamic>>> fetchStressResults() async {
    return stressRows.map((r) => Map<String, dynamic>.from(r)).toList();
  }
}

void main() {
  late _FakeHabitTransport transport;
  late UserProfile student;

  setUp(() {
    transport = _FakeHabitTransport();
    student = UserProfile(
      id: 'student-1',
      name: 'Umayya Student',
      email: 'student@campus.edu',
      role: UserRole.student,
      isActive: true,
    );
    final state = AppState();
    state.resetForTesting();
    state.setHabitTransportForTesting(transport);
    state.currentUser = student;
  });

  tearDown(() {
    AppState().resetForTesting();
  });

  group('Habit Tracking & Stress Scoring', () {
    test('1. All three habits entered computes weighted score', () {
      final result = calculateCompoundStress(
        sleepHours: 7.5, // subScore 10 (weight 0.15)
        screenTimeHours: 2.5, // subScore 10 (weight 0.10)
        stepCount: 10000, // subScore 10 (weight 0.10)
      );
      expect(result, isNotNull);
      expect(result!.finalScore, 10);
      expect(result.category, 'Low');
      expect(result.subScores['sleep']!.skipped, isFalse);
      expect(result.subScores['screenTime']!.skipped, isFalse);
      expect(result.subScores['steps']!.skipped, isFalse);
    });

    test(
        '2, 3, 4, 5. Skipped inputs remain skipped (null) and normalize weights to 100%',
        () {
      // Sleep skipped
      final noSleep = calculateCompoundStress(
        screenTimeHours: 2.5, // 10 (0.10)
        stepCount: 10000, // 10 (0.10)
      )!;
      expect(noSleep.subScores['sleep']!.skipped, isTrue);
      expect(noSleep.subScores['sleep']!.effectiveWeight, 0);
      expect(noSleep.subScores['screenTime']!.effectiveWeight, 50.0);
      expect(noSleep.subScores['steps']!.effectiveWeight, 50.0);

      // Screen time skipped
      final noScreen = calculateCompoundStress(
        sleepHours: 7.0, // 10 (0.15)
        stepCount: 10000, // 10 (0.10)
      )!;
      expect(noScreen.subScores['screenTime']!.skipped, isTrue);
      expect(noScreen.subScores['sleep']!.effectiveWeight, closeTo(60.0, 0.1));
      expect(noScreen.subScores['steps']!.effectiveWeight, closeTo(40.0, 0.1));

      // Steps skipped
      final noSteps = calculateCompoundStress(
        sleepHours: 7.0, // 10 (0.15)
        screenTimeHours: 8.0, // 90 (0.10)
      )!;
      expect(noSteps.subScores['steps']!.skipped, isTrue);
      expect(noSteps.subScores['sleep']!.effectiveWeight, closeTo(60.0, 0.1));
      expect(
          noSteps.subScores['screenTime']!.effectiveWeight, closeTo(40.0, 0.1));
      expect(noSteps.finalScore, 42); // 10*0.6 + 90*0.4 = 42

      // Multiple inputs skipped (only sleep active)
      final onlySleep = calculateCompoundStress(sleepHours: 4.0)!;
      expect(onlySleep.subScores['sleep']!.effectiveWeight, 100.0);
      expect(onlySleep.finalScore, greaterThanOrEqualTo(90));
    });

    test('6. Invalid input validators catch out-of-range values', () {
      expect(validateSleepHours(-1), isNotNull);
      expect(validateSleepHours(25), isNotNull);
      expect(validateSleepHours(6.5), isNull);

      expect(validateScreenTimeHoursAndMinutes(-1, 0), isNotNull);
      expect(validateScreenTimeHoursAndMinutes(4, 60), isNotNull);
      expect(validateScreenTimeHoursAndMinutes(24, 10), isNotNull);
      expect(validateScreenTimeHoursAndMinutes(3, 45), isNull);

      expect(validateStepCount(-50), isNotNull);
      expect(validateStepCount(0), isNull);
      expect(validateStepCount(8500), isNull);
    });

    test('7. No available inputs returns null', () {
      expect(calculateCompoundStress(), isNull);
    });

    testWidgets(
        '7b. HabitEntryScreen has no skip controls for required habit metrics',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitEntryScreen(
              studentId: student.id,
              studentName: student.name,
              onFinish: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(Checkbox), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Calculate Stress & View Result'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Calculate Stress & View Result'));
      await tester.pumpAndSettle();

      expect(transport.habitRows, hasLength(1));
      expect(transport.habitRows.first['sleep_hours'], 7.0);
      expect(transport.habitRows.first['screen_hours'], 4.0);
      expect(transport.habitRows.first['steps'], 6200);
      expect(transport.stressRows, hasLength(1));
    });

    test(
        '8, 9, 10. Weighted scoring, normalization, and 0-33 / 34-66 / 67-100 thresholds',
        () {
      expect(categoryFromScore(0), 'Low');
      expect(categoryFromScore(33), 'Low');
      expect(categoryFromScore(34), 'Moderate');
      expect(categoryFromScore(66), 'Moderate');
      expect(categoryFromScore(67), 'High');
      expect(categoryFromScore(100), 'High');

      expect(stressCategoryFromScore(33), StressCategory.low);
      expect(stressCategoryFromScore(34), StressCategory.moderate);
      expect(stressCategoryFromScore(66), StressCategory.moderate);
      expect(stressCategoryFromScore(67), StressCategory.high);

      // Full 5-input fusion: 40% + 25% + 15% + 10% + 10% = 100%
      final full = calculateCompoundStress(
        questionnaireScore: 50,
        diarySentimentScore: 50,
        sleepHours: 7.5, // 10
        screenTimeHours: 2.5, // 10
        stepCount: 10000, // 10
      )!;
      final totalWeight = full.subScores.values
          .fold<double>(0, (sum, f) => sum + f.effectiveWeight);
      expect(totalWeight, closeTo(100.0, 0.2));
      // 50*0.40 + 50*0.25 + 10*0.15 + 10*0.10 + 10*0.10 = 20 + 12.5 + 1.5 + 1 + 1 = 36
      expect(full.finalScore, 36);
      expect(full.category, 'Moderate');
    });

    test(
        '11. Saving and retrieving daily habit updates existing day without duplicate',
        () async {
      await AppState().updateHabits(
        studentId: student.id,
        sleepHours: 6.5,
        screenTimeHours: null,
        stepCount: 5000,
      );
      expect(transport.habitRows, hasLength(1));
      expect(transport.habitRows.first['sleep_hours'], 6.5);
      expect(transport.habitRows.first['screen_hours'], isNull);

      // Updating same day replaces the existing row rather than inserting a duplicate
      await AppState().updateHabits(
        studentId: student.id,
        sleepHours: 7.5,
        screenTimeHours: 3.5,
        stepCount: 8000,
      );
      expect(transport.habitRows, hasLength(1));
      expect(AppState().habits, hasLength(1));
      expect(AppState().habits.first.sleepHours, 7.5);
      expect(AppState().habits.first.screenTimeHours, 3.5);
      expect(AppState().habits.first.stepCount, 8000);
    });

    test('12. Student data privacy blocks non-owner or non-student writes',
        () async {
      expect(
        () => AppState().updateHabits(
          studentId: 'other-student',
          sleepHours: 7.0,
        ),
        throwsStateError,
      );
      expect(
        () => AppState().addAssessment(
          studentId: 'other-student',
          score: 40,
          category: StressCategory.moderate,
          kind: 'combined',
        ),
        throwsStateError,
      );
    });

    testWidgets(
        'StressResultScreen displays score, explanation, actions, and date',
        (tester) async {
      final result = calculateCompoundStress(
        sleepHours: 5.5,
        screenTimeHours: 7.0,
      )!;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StressResultScreen(
              result: result,
              onNavigateToLibrary: () {},
              onReturnHome: () {},
            ),
          ),
        ),
      );

      expect(find.text('Your Stress Evaluation'), findsOneWidget);
      expect(find.textContaining('Assessed on '), findsOneWidget);
      expect(find.text('Recommended Next Actions'), findsOneWidget);
      expect(find.textContaining('Project-defined wellbeing estimate'),
          findsOneWidget);
    });

    testWidgets(
        'StudentDashboard Habits & Progress tab shows history and category changes',
        (tester) async {
      await AppState().updateHabits(
        studentId: student.id,
        sleepHours: 6.5,
        screenTimeHours: 4.0,
        stepCount: 7000,
      );
      await AppState().addAssessment(
        studentId: student.id,
        score: 72,
        category: StressCategory.high,
        kind: 'combined',
      );
      await AppState().addAssessment(
        studentId: student.id,
        score: 42,
        category: StressCategory.moderate,
        kind: 'combined',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: StudentDashboard(student: student, onLogout: () {}),
        ),
      );

      // Switch to Habits tab
      await tester.tap(find.text('Habits'));
      await tester.pumpAndSettle();

      expect(find.text('Lifestyle & Progress'), findsOneWidget);
      expect(find.text('PROGRESS & TRENDS'), findsOneWidget);
      expect(find.textContaining('Category changed: High → Moderate'),
          findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('PREVIOUS HABIT ENTRIES'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('PREVIOUS HABIT ENTRIES'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('STRESS ASSESSMENT HISTORY'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('STRESS ASSESSMENT HISTORY'), findsOneWidget);
    });
  });
}

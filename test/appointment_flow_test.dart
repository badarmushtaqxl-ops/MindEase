import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindease/models/app_models.dart';
import 'package:mindease/screens/counsellor/counsellor_dashboard.dart';
import 'package:mindease/screens/student/book_appointment_screen.dart';
import 'package:mindease/screens/student/student_dashboard.dart';
import 'package:mindease/services/app_state.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAppointmentTransport implements AppointmentTransport {
  final List<Map<String, dynamic>> storedAppointments = [];
  final List<Map<String, dynamic>> sentNotifications = [];
  bool failInsert = false;
  bool failUpdate = false;
  Duration insertDelay = Duration.zero;
  int _nextId = 1;

  @override
  Future<void> insertAppointment(Map<String, dynamic> payload) async {
    if (insertDelay > Duration.zero) {
      await Future.delayed(insertDelay);
    }
    if (failInsert) {
      throw const PostgrestException(message: 'Database connection failed');
    }
    storedAppointments.add({
      'id': 'apt-${_nextId++}',
      ...payload,
      'student': {'full_name': 'Umayya Student'},
      'counsellor': {'full_name': 'Dr. Sara'},
    });
  }

  @override
  Future<void> updateAppointmentStatus(
      String appointmentId, String status) async {
    if (failUpdate) {
      throw const PostgrestException(message: 'Could not update appointment');
    }
    for (final row in storedAppointments) {
      if (row['id'] == appointmentId) {
        row['status'] = status;
      }
    }
  }

  @override
  Future<void> insertNotification(Map<String, dynamic> payload) async {
    sentNotifications.add(payload);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchAppointments() async {
    return storedAppointments.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  @override
  Future<bool> hasConflictingAppointment({
    required String studentId,
    required String counsellorId,
    required String scheduledAtIso,
  }) async {
    return storedAppointments.any((r) =>
        r['student_id'] == studentId &&
        r['counselor_id'] == counsellorId &&
        r['scheduled_at'] == scheduledAtIso &&
        (r['status'] == 'pending' || r['status'] == 'confirmed'));
  }
}

void main() {
  late _FakeAppointmentTransport transport;
  late UserProfile student;
  late UserProfile counsellor;
  late String tomorrowStr;

  setUp(() {
    transport = _FakeAppointmentTransport();
    student = UserProfile(
      id: 'student-1',
      name: 'Umayya Student',
      email: 'student@campus.edu',
      role: UserRole.student,
      shareDataWithCounsellor: true,
      isActive: true,
    );
    counsellor = UserProfile(
      id: 'counsellor-1',
      name: 'Dr. Sara',
      email: 'sara@campus.edu',
      role: UserRole.counsellor,
      title: 'Senior Counsellor',
      fee: 'Free',
      isActive: true,
    );
    tomorrowStr = DateFormat('yyyy-MM-dd')
        .format(DateTime.now().toLocal().add(const Duration(days: 1)));

    final state = AppState();
    state.resetForTesting();
    state.setAppointmentTransportForTesting(transport);
    state.currentUser = student;
    state.counsellors = [counsellor];
  });

  tearDown(() {
    AppState().resetForTesting();
  });

  group('Appointment booking & management flow', () {
    test(
        '1. Valid appointment submission inserts pending row and refreshes list',
        () async {
      await AppState().bookAppointment(
        studentId: student.id,
        studentName: student.name,
        counsellorId: counsellor.id,
        dateStr: tomorrowStr,
        timeStr: '10:00',
        sessionType: 'video',
        fee: 'Free',
        notes: 'Exam stress support',
      );

      expect(transport.storedAppointments, hasLength(1));
      final row = transport.storedAppointments.first;
      expect(row['student_id'], student.id);
      expect(row['counselor_id'], counsellor.id);
      expect(row['status'], 'pending');
      expect(row['mode'], 'video');
      expect(row['notes'], 'Exam stress support');
      expect(row['scheduled_at'].toString().endsWith('Z'), isTrue);

      expect(AppState().appointments, hasLength(1));
      expect(AppState().appointments.first.status, AppointmentStatus.pending);
      expect(transport.sentNotifications, hasLength(1));
      expect(transport.sentNotifications.first['user_id'], counsellor.id);
    });

    test('2. Missing form fields are rejected', () async {
      expect(
        () => AppState().bookAppointment(
          studentId: student.id,
          studentName: student.name,
          counsellorId: '',
          dateStr: tomorrowStr,
          timeStr: '10:00',
          sessionType: 'video',
          fee: 'Free',
        ),
        throwsArgumentError,
      );

      expect(
        () => AppState().bookAppointment(
          studentId: student.id,
          studentName: student.name,
          counsellorId: counsellor.id,
          dateStr: '',
          timeStr: '10:00',
          sessionType: 'video',
          fee: 'Free',
        ),
        throwsArgumentError,
      );

      expect(
        () => AppState().bookAppointment(
          studentId: student.id,
          studentName: student.name,
          counsellorId: counsellor.id,
          dateStr: tomorrowStr,
          timeStr: '99:99',
          sessionType: 'video',
          fee: 'Free',
        ),
        throwsArgumentError,
      );
    });

    test('3. Past appointment date is prevented', () async {
      final yesterdayStr = DateFormat('yyyy-MM-dd')
          .format(DateTime.now().toLocal().subtract(const Duration(days: 1)));

      expect(
        () => AppState().bookAppointment(
          studentId: student.id,
          studentName: student.name,
          counsellorId: counsellor.id,
          dateStr: yesterdayStr,
          timeStr: '10:00',
          sessionType: 'video',
          fee: 'Free',
        ),
        throwsArgumentError,
      );
      expect(transport.storedAppointments, isEmpty);
    });

    test('4. Duplicate submission is prevented (sequential and concurrent)',
        () async {
      await AppState().bookAppointment(
        studentId: student.id,
        studentName: student.name,
        counsellorId: counsellor.id,
        dateStr: tomorrowStr,
        timeStr: '10:00',
        sessionType: 'video',
        fee: 'Free',
      );

      expect(
        () => AppState().bookAppointment(
          studentId: student.id,
          studentName: student.name,
          counsellorId: counsellor.id,
          dateStr: tomorrowStr,
          timeStr: '10:00',
          sessionType: 'video',
          fee: 'Free',
        ),
        throwsStateError,
      );
      expect(transport.storedAppointments, hasLength(1));

      // Concurrent submission guard for a different slot
      transport.insertDelay = const Duration(milliseconds: 50);
      final first = AppState().bookAppointment(
        studentId: student.id,
        studentName: student.name,
        counsellorId: counsellor.id,
        dateStr: tomorrowStr,
        timeStr: '11:30',
        sessionType: 'chat',
        fee: 'Free',
      );
      expect(
        () => AppState().bookAppointment(
          studentId: student.id,
          studentName: student.name,
          counsellorId: counsellor.id,
          dateStr: tomorrowStr,
          timeStr: '13:00',
          sessionType: 'chat',
          fee: 'Free',
        ),
        throwsStateError,
      );
      await first;
      expect(transport.storedAppointments, hasLength(2));
    });

    test('5. Invalid or inactive counsellor is rejected', () async {
      expect(
        () => AppState().bookAppointment(
          studentId: student.id,
          studentName: student.name,
          counsellorId: 'non-existent-id',
          dateStr: tomorrowStr,
          timeStr: '10:00',
          sessionType: 'video',
          fee: 'Free',
        ),
        throwsArgumentError,
      );
    });

    testWidgets(
        '6. Database failure shows error message and preserves entered form text',
        (tester) async {
      transport.failInsert = true;

      await tester.pumpWidget(
        MaterialApp(
          home: BookAppointmentScreen(
            studentId: student.id,
            studentName: student.name,
          ),
        ),
      );

      await tester.enterText(
          find.byType(TextField), 'Preserved reason for visit');
      await tester.tap(find.text('Submit Appointment Request'));
      await tester.pumpAndSettle();

      expect(find.text('Database connection failed'), findsWidgets);
      expect(find.text('Preserved reason for visit'), findsOneWidget);
      expect(find.text('Appointment Request Sent!'), findsNothing);
    });

    testWidgets(
        '7, 8, 9, 10. Counsellor receives, accepts/rejects, and student sees updated status',
        (tester) async {
      // Student books a session
      await AppState().bookAppointment(
        studentId: student.id,
        studentName: student.name,
        counsellorId: counsellor.id,
        dateStr: tomorrowStr,
        timeStr: '10:00',
        sessionType: 'video',
        fee: 'Free',
        notes: 'Need guidance',
      );

      // 10 (initial): Student sees Pending status on StudentDashboard
      await tester.pumpWidget(
        MaterialApp(
          home: StudentDashboard(student: student, onLogout: () {}),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('Pending'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Dr. Sara'), findsOneWidget);

      // 7: Counsellor receives the request in Pending Requests
      AppState().currentUser = counsellor;
      await tester.pumpWidget(
        MaterialApp(
          home: CounsellorDashboard(counsellor: counsellor, onLogout: () {}),
        ),
      );
      expect(find.text('PENDING REQUESTS'), findsOneWidget);
      expect(find.text('Umayya Student'), findsOneWidget);
      expect(find.text('Note: Need guidance'), findsOneWidget);

      // 8: Counsellor accepts the request
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      expect(transport.storedAppointments.first['status'], 'confirmed');
      expect(AppState().appointments.first.status, AppointmentStatus.confirmed);

      // 10 (after accept): Student sees Confirmed status
      AppState().currentUser = student;
      await tester.pumpWidget(
        MaterialApp(
          home: StudentDashboard(student: student, onLogout: () {}),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('Confirmed'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Confirmed'), findsOneWidget);

      // 9: Counsellor declines a new pending request -> status becomes cancelled
      await AppState().bookAppointment(
        studentId: student.id,
        studentName: student.name,
        counsellorId: counsellor.id,
        dateStr: tomorrowStr,
        timeStr: '15:30',
        sessionType: 'chat',
        fee: 'Free',
      );
      final secondApt = AppState()
          .appointments
          .firstWhere((a) => a.status == AppointmentStatus.pending);
      await AppState()
          .updateAppointmentStatus(secondApt, AppointmentStatus.cancelled);

      // 10 (after decline): Student sees Cancelled status
      await tester.pumpWidget(
        MaterialApp(
          home: StudentDashboard(student: student, onLogout: () {}),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('Cancelled'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Confirmed'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);
    });
  });
}

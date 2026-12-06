import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindease/models/app_models.dart';
import 'package:mindease/screens/student/diary_screen.dart';
import 'package:mindease/services/app_state.dart';

class _FakeDiaryTransport implements DiaryTransport {
  final List<Map<String, dynamic>> rows = [];
  bool failFetch = false;
  bool failWrite = false;
  int _nextId = 1;

  @override
  Future<List<Map<String, dynamic>>> fetchDiaryEntries(String userId) async {
    if (failFetch) throw Exception('Network error');
    return rows
        .where((r) => r['user_id'] == userId)
        .map((r) => Map<String, dynamic>.from(r))
        .toList();
  }

  @override
  Future<void> insertDiaryEntry(Map<String, dynamic> payload) async {
    if (failWrite) throw Exception('Database write failed');
    rows.insert(0, {
      'id': 'diary-${_nextId++}',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      ...payload,
    });
  }

  @override
  Future<void> updateDiaryEntry(
      String entryId, String userId, String body) async {
    if (failWrite) throw Exception('Database update failed');
    for (final r in rows) {
      if (r['id'] == entryId && r['user_id'] == userId) {
        r['body'] = body;
      }
    }
  }

  @override
  Future<void> deleteDiaryEntry(String entryId, String userId) async {
    if (failWrite) throw Exception('Database delete failed');
    rows.removeWhere((r) => r['id'] == entryId && r['user_id'] == userId);
  }
}

void main() {
  late _FakeDiaryTransport transport;
  late UserProfile studentA;
  late UserProfile studentB;
  late UserProfile counsellor;

  setUp(() {
    transport = _FakeDiaryTransport();
    studentA = UserProfile(
      id: 'student-a',
      name: 'Student A',
      email: 'a@campus.edu',
      role: UserRole.student,
      isActive: true,
    );
    studentB = UserProfile(
      id: 'student-b',
      name: 'Student B',
      email: 'b@campus.edu',
      role: UserRole.student,
      isActive: true,
    );
    counsellor = UserProfile(
      id: 'counsellor-1',
      name: 'Dr. Sara',
      email: 'sara@campus.edu',
      role: UserRole.counsellor,
      isActive: true,
    );

    final state = AppState();
    state.resetForTesting();
    state.setDiaryTransportForTesting(transport);
    state.currentUser = studentA;
  });

  tearDown(() {
    AppState().resetForTesting();
  });

  group('Phase 3: Private Diary Entries Integration', () {
    test(
        'Create, view, edit, and delete diary entries for authenticated student',
        () async {
      await AppState().addDiaryEntry('Feeling hopeful today');
      expect(AppState().diaryEntries, hasLength(1));
      expect(AppState().diaryEntries.first.userId, studentA.id);
      expect(AppState().diaryEntries.first.body, 'Feeling hopeful today');

      final id = AppState().diaryEntries.first.id;
      await AppState().updateDiaryEntry(id, 'Updated reflection');
      expect(AppState().diaryEntries.first.body, 'Updated reflection');

      await AppState().deleteDiaryEntry(id);
      expect(AppState().diaryEntries, isEmpty);

      // Empty body rejected
      expect(() => AppState().addDiaryEntry('   '), throwsArgumentError);
    });

    test(
        'Student A cannot access Student B diary entries, and counsellors are blocked',
        () async {
      await AppState().addDiaryEntry('Student A private thought');
      expect(AppState().diaryEntries, hasLength(1));

      // Switch to Student B
      AppState().currentUser = studentB;
      await AppState().refreshDiaryEntries();
      expect(AppState().diaryEntries, isEmpty);

      // Counsellor cannot create, edit, or delete diary entries
      AppState().currentUser = counsellor;
      await AppState().refreshDiaryEntries();
      expect(AppState().diaryEntries, isEmpty);
      expect(
        () => AppState().addDiaryEntry('Counsellor attempt'),
        throwsStateError,
      );
    });

    testWidgets(
        'DiaryScreen shows empty state, creates/edits/deletes, and handles errors',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: DiaryScreen()));

      // Empty state
      expect(find.text('No diary entries yet'), findsOneWidget);
      expect(
        find.textContaining('This is your private space.'),
        findsOneWidget,
      );

      // Create entry
      await tester.enterText(find.byType(TextField), 'Today was peaceful');
      await tester.tap(find.text('Save Entry'));
      await tester.pumpAndSettle();

      expect(
        find.text('Your diary entry has been saved privately.'),
        findsOneWidget,
      );
      expect(find.text('Today was peaceful'), findsOneWidget);

      // Edit entry
      await tester.tap(find.byTooltip('Edit entry'));
      await tester.pump();
      expect(find.text('Edit Diary Entry'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Today was very calm');
      await tester.tap(find.text('Update Entry'));
      await tester.pumpAndSettle();
      expect(find.text('Today was very calm'), findsOneWidget);

      // Delete entry with confirmation dialog
      await tester.tap(find.byTooltip('Delete entry'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Diary Entry?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('No diary entries yet'), findsOneWidget);

      // Database write error
      transport.failWrite = true;
      await tester.enterText(find.byType(TextField), 'Will fail');
      await tester.tap(find.text('Save Entry'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Could not save your diary entry.'),
        findsOneWidget,
      );
    });
  });
}

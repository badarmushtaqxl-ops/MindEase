import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindease/models/app_models.dart';
import 'package:mindease/screens/student/breathing_screen.dart';
import 'package:mindease/screens/student/content_library_screen.dart';
import 'package:mindease/services/app_state.dart';
import 'package:mindease/services/recommendation_service.dart';

class _FakeContentTransport implements ContentTransport {
  final List<Map<String, dynamic>> items = [];
  final Set<String> favoriteIds = {};
  final List<Map<String, dynamic>> ratings = [];
  int _ratingId = 1;

  @override
  Future<List<Map<String, dynamic>>> fetchActiveContentItems() async {
    return items
        .where((r) => r['is_active'] != false)
        .map((r) => Map<String, dynamic>.from(r))
        .toList();
  }

  @override
  Future<List<String>> fetchFavoriteIds(String userId) async {
    return favoriteIds.toList();
  }

  @override
  Future<void> addFavorite(String userId, String contentId) async {
    if (favoriteIds.contains(contentId)) {
      throw Exception('duplicate key value violates unique constraint');
    }
    favoriteIds.add(contentId);
  }

  @override
  Future<void> removeFavorite(String userId, String contentId) async {
    favoriteIds.remove(contentId);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchActivityRatings(String userId) async {
    return ratings
        .where((r) => r['user_id'] == userId)
        .map((r) => Map<String, dynamic>.from(r))
        .toList();
  }

  @override
  Future<void> insertActivityRating(Map<String, dynamic> payload) async {
    ratings.add({
      'id': 'rat-${_ratingId++}',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      ...payload,
    });
  }

  @override
  Future<List<Map<String, dynamic>>> fetchContentAvgImprovement() async {
    return [];
  }
}

void main() {
  late _FakeContentTransport transport;
  late UserProfile student;

  setUp(() {
    transport = _FakeContentTransport();
    transport.items.addAll([
      {
        'id': 'c1',
        'title': 'Ocean Waves Music',
        'type': 'music',
        'language': 'English',
        'duration_min': 10,
        'url': 'https://example.com/ocean',
        'thumbnail': '',
        'tags': ['calm', 'sleep'],
        'target_stress_level': ['Moderate', 'Low'],
        'description': 'Gentle ocean sounds',
        'is_active': true,
      },
      {
        'id': 'c2',
        'title': 'Grounding Exercise',
        'type': 'exercise',
        'language': 'English',
        'duration_min': 5,
        'url': 'https://example.com/grounding',
        'thumbnail': '',
        'tags': ['grounding', 'exams'],
        'target_stress_level': ['High'],
        'description': '5-4-3-2-1 sensory grounding',
        'is_active': true,
      },
      {
        'id': 'c3',
        'title': 'Draft Unpublished Story',
        'type': 'story',
        'language': 'Urdu',
        'duration_min': 4,
        'url': '',
        'thumbnail': '',
        'tags': ['story'],
        'target_stress_level': ['Low'],
        'description': 'Unpublished draft',
        'is_active': false,
      },
    ]);

    student = UserProfile(
      id: 'student-1',
      name: 'Umayya Student',
      email: 'student@campus.edu',
      role: UserRole.student,
      isActive: true,
    );

    final state = AppState();
    state.resetForTesting();
    state.setContentTransportForTesting(transport);
    state.currentUser = student;
  });

  tearDown(() {
    AppState().resetForTesting();
  });

  group('Module 6: Content Library, Recommendations, Favourites & Breathing',
      () {
    test(
        '1, 2, 3, 14, 15. Browsing, category filter, search, and unpublished visibility',
        () async {
      await AppState().refreshContentLibrary();

      // Only published (is_active = true) items appear in student library
      expect(AppState().contentItems, hasLength(2));
      expect(AppState().contentItems.any((c) => c.id == 'c3'), isFalse);

      // Category filter
      final musicOnly = RecommendationService.rankContent(
        items: AppState().contentItems,
        stressCategory: 'Moderate',
        categoryFilter: 'music',
      );
      expect(musicOnly, hasLength(1));
      expect(musicOnly.first.id, 'c1');

      // Search
      final searched = RecommendationService.rankContent(
        items: AppState().contentItems,
        stressCategory: 'High',
        searchQuery: 'grounding',
      );
      expect(searched, hasLength(1));
      expect(searched.first.id, 'c2');

      // High stress ranks grounding exercise above music
      final highRanked = RecommendationService.rankContent(
        items: AppState().contentItems,
        stressCategory: 'High',
        stressFactors: ['Semester exams'],
      );
      expect(highRanked.first.id, 'c2');
    });

    test('6, 7, 8. Favourites add, duplicate guard, and remove', () async {
      await AppState().refreshContentLibrary();

      await AppState().toggleFavourite('c1');
      expect(AppState().favouriteIds.contains('c1'), isTrue);
      expect(transport.favoriteIds.contains('c1'), isTrue);

      // Duplicate add via transport throws duplicate error -> handled cleanly if called directly
      await expectLater(
        transport.addFavorite(student.id, 'c1'),
        throwsException,
      );

      // Remove favourite
      await AppState().toggleFavourite('c1');
      expect(AppState().favouriteIds.contains('c1'), isFalse);
      expect(transport.favoriteIds.contains('c1'), isFalse);
    });

    test(
        '9, 10, 11. Activity ratings (1-5) save without altering official assessments',
        () async {
      await AppState().refreshContentLibrary();
      expect(AppState().assessments, isEmpty);

      await AppState().saveActivityRating(
        contentId: 'c2',
        beforeRating: 5,
        afterRating: 2,
      );

      expect(transport.ratings, hasLength(1));
      expect(transport.ratings.first['stress_before'], 5);
      expect(transport.ratings.first['stress_after'], 2);
      expect(AppState().myRatings, hasLength(1));
      expect(AppState().myRatings.first.dropScore, 3);
      // Official stress assessments remain untouched
      expect(AppState().assessments, isEmpty);

      // Out-of-range rating rejected
      expect(
        () => AppState().saveActivityRating(
          contentId: 'c2',
          beforeRating: 10,
          afterRating: 2,
        ),
        throwsArgumentError,
      );
    });

    testWidgets(
        '4, 5, 9, 10, 11. ContentDetailScreen handles missing media & saves 1-5 rating',
        (tester) async {
      await AppState().refreshContentLibrary();
      const missingMediaItem = ContentItem(
        id: 'c-missing',
        title: 'Offline Activity',
        type: 'exercise',
        durationMinutes: 5,
        url: '',
        description: 'No URL attached',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ContentDetailScreen(item: missingMediaItem),
        ),
      );

      await tester.tap(find.text('Open Activity'));
      await tester.pump();
      expect(
        find.text('This activity does not have a valid media link yet.'),
        findsOneWidget,
      );

      // Save 1-5 rating
      await tester.scrollUntilVisible(
        find.text('Save Stress Rating'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save Stress Rating'));
      await tester.pumpAndSettle();

      expect(find.text('Feedback Saved'), findsOneWidget);
      expect(transport.ratings, hasLength(1));
    });

    testWidgets(
        '12. Breathing478Screen supports Start, Pause, Resume, Finish and timer',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Breathing478Screen()),
      );

      expect(find.text('Start Session'), findsOneWidget);
      expect(find.textContaining('Timer: 00:00'), findsOneWidget);

      // Start
      await tester.tap(find.text('Start Session'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Finish'), findsOneWidget);

      // Pause
      await tester.tap(find.text('Pause'));
      await tester.pump();
      expect(find.text('Resume'), findsOneWidget);
      expect(find.text('Paused'), findsOneWidget);

      // Resume
      await tester.tap(find.text('Resume'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Pause'), findsOneWidget);

      // Finish
      await tester.tap(find.text('Finish'));
      await tester.pump();
      expect(find.textContaining('Session complete!'), findsOneWidget);
      expect(find.text('Start New Session'), findsOneWidget);
    });
  });
}

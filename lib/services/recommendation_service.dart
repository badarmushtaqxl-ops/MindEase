// lib/services/recommendation_service.dart
// MindEase – Module 6: Personalized Wellness Content Recommendation Service

import '../models/app_models.dart';

/// Consistent 1–5 pre/post activity stress rating scale labels.
String stressRatingScaleLabel(int rating) {
  switch (rating) {
    case 1:
      return 'Very relaxed';
    case 2:
      return 'Relaxed';
    case 3:
      return 'Neutral';
    case 4:
      return 'Stressed';
    case 5:
      return 'Very stressed';
    default:
      return 'Neutral';
  }
}

class RecommendationService {
  /// Returns calm, non-clinical guidance tailored to the student's stress category.
  static String supportiveGuidanceFor(String stressCategory) {
    switch (stressCategory) {
      case 'High':
        return 'Focus on grounding and guided relaxation exercises. If stress feels overwhelming, consider booking a session with a campus counsellor.';
      case 'Moderate':
        return 'Guided breathing, calming music, and encouraging stories can help you reset and restore balance.';
      default:
        return 'Keep nurturing healthy routines with positive stories, mindfulness, and relaxing music.';
    }
  }

  /// Filters to published/active content and ranks items using stress category,
  /// stress factors, student favourites, personal activity ratings, and preferences.
  static List<ContentItem> rankContent({
    required List<ContentItem> items,
    required String stressCategory,
    List<String> stressFactors = const [],
    List<ActivityRating> myRatings = const [],
    String? studentId,
    String categoryFilter = 'all', // 'all' | 'favourites' | type
    String languageFilter = 'all',
    String searchQuery = '',
    String? preferredLanguage,
  }) {
    final personalDrop = <String, int>{};
    for (final r in myRatings) {
      if (studentId != null && r.userId != studentId) continue;
      final prev = personalDrop[r.contentId] ?? 0;
      if (r.dropScore > prev) personalDrop[r.contentId] = r.dropScore;
    }

    final query = searchQuery.trim().toLowerCase();
    final factorTokens = stressFactors
        .expand((f) => f.toLowerCase().split(RegExp(r'\s+')))
        .where((w) => w.length >= 4)
        .toSet();

    final filtered = items.where((item) {
      if (!item.isActive) return false;

      if (categoryFilter == 'favourites') {
        if (!item.isFavourite) return false;
      } else if (categoryFilter != 'all' && item.type != categoryFilter) {
        return false;
      }

      if (languageFilter != 'all' &&
          item.language.toLowerCase() != languageFilter.toLowerCase()) {
        return false;
      }

      if (query.isNotEmpty) {
        final inTitle = item.title.toLowerCase().contains(query);
        final inDesc = item.description.toLowerCase().contains(query);
        final inTags = item.tags.any((t) => t.toLowerCase().contains(query));
        final inLang = item.language.toLowerCase().contains(query);
        if (!inTitle && !inDesc && !inTags && !inLang) return false;
      }

      return true;
    }).toList();

    final scored = filtered.map((item) {
      double score = 0;

      if (item.targetStressLevel.contains(stressCategory)) {
        score += 50;
      }

      // Category alignment per stress level
      if (stressCategory == 'High' &&
          (item.type == 'exercise' || item.type == 'recitation')) {
        score += 30;
      } else if (stressCategory == 'Moderate' &&
          (item.type == 'exercise' ||
              item.type == 'music' ||
              item.type == 'story')) {
        score += 20;
      } else if (stressCategory == 'Low' &&
          (item.type == 'story' || item.type == 'music')) {
        score += 20;
      }

      // Match against student's reported stress factors
      for (final token in factorTokens) {
        if (item.tags.any((t) => t.toLowerCase().contains(token)) ||
            item.title.toLowerCase().contains(token) ||
            item.description.toLowerCase().contains(token)) {
          score += 12;
        }
      }

      if (preferredLanguage != null &&
          item.language.toLowerCase() == preferredLanguage.toLowerCase()) {
        score += 10;
      }

      if (item.isFavourite) {
        score += 40;
      }

      score += (personalDrop[item.id] ?? 0) * 8;
      score += item.averageRatingDrop * 5;

      return (item: item, score: score);
    }).toList();

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((e) => e.item).toList();
  }
}

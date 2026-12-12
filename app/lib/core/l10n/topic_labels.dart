import 'app_localizations.dart';

/// Diary topic codes from the backend ("studies", "work", …) in the app's language.
/// "exams" and "friends" are kept for diary entries saved before 2026-12-06.
String topicLabel(AppLocalizations l10n, String code) => switch (code) {
  'studies' => l10n.topic_studies,
  'exams' => l10n.topic_exams,
  'assignments' => l10n.topic_assignments,
  'work' => l10n.topic_work,
  'family' => l10n.topic_family,
  'caregiving' => l10n.topic_caregiving,
  'relationships' => l10n.topic_relationships,
  'friends' => l10n.topic_friends,
  'money' => l10n.topic_money,
  'health' => l10n.topic_health,
  'sleep' => l10n.topic_sleep,
  'future' => l10n.topic_future,
  'loneliness' => l10n.topic_loneliness,
  'other' => l10n.topic_other,
  'good_mood' => l10n.topic_good_mood,
  'rest' => l10n.topic_rest,
  'social' => l10n.topic_social,
  'exercise' => l10n.topic_exercise,
  'faith' => l10n.topic_faith,
  _ => code,
};

/// The topic chips to show, by the diary's mood (DECISIONS 2026-12-12):
/// calm → its good things (may be none), ordinary day → none, stressed →
/// its topics or "General stress", too short → none. Entries without a mood
/// (saved earlier, or scored without the model) keep the old rule: never
/// empty ("General stress" when nothing matched).
List<String> shownTopics(
  List<String> topics, {
  String? mood,
  bool tooShort = false,
}) {
  if (tooShort || mood == 'ordinary') return const [];
  if (mood == 'calm') {
    return [
      for (final t in topics)
        if (t != 'other') t,
    ];
  }
  return topics.isEmpty ? const ['other'] : topics;
}

import 'app_localizations.dart';

/// Diary topic codes from the backend ("exams", "sleep", …) in the app's language.
String topicLabel(AppLocalizations l10n, String code) => switch (code) {
  'studies' => l10n.topic_studies,
  'exams' => l10n.topic_exams,
  'sleep' => l10n.topic_sleep,
  'family' => l10n.topic_family,
  'friends' => l10n.topic_friends,
  'money' => l10n.topic_money,
  'health' => l10n.topic_health,
  _ => code,
};

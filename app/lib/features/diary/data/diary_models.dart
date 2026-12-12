import 'package:flutter/widgets.dart';

/// Language chip on the diary screen (same codes as the backend).
enum DiaryLanguage {
  en('en'),
  ur('ur'),
  urLatn('ur_latn');

  const DiaryLanguage(this.apiCode);

  final String apiCode;

  static DiaryLanguage fromApi(String? code) => values.firstWhere(
    (l) => l.apiCode == code,
    orElse: () => DiaryLanguage.en,
  );

  Locale get locale => switch (this) {
    DiaryLanguage.en => const Locale('en'),
    DiaryLanguage.ur => const Locale('ur'),
    DiaryLanguage.urLatn => const Locale.fromSubtags(
      languageCode: 'ur',
      scriptCode: 'Latn',
    ),
  };

  TextDirection get direction =>
      this == DiaryLanguage.ur ? TextDirection.rtl : TextDirection.ltr;
}

class DiaryEntry {
  const DiaryEntry({
    required this.id,
    required this.text,
    required this.language,
    required this.topics,
    required this.safetyFlag,
    this.tooShort = false,
    this.mood,
  });

  factory DiaryEntry.fromJson(Map<String, dynamic> j) => DiaryEntry(
    id: j['id'] as String,
    text: j['text'] as String,
    language: DiaryLanguage.fromApi(j['language'] as String?),
    topics: [for (final t in (j['topics'] as List? ?? const [])) t as String],
    safetyFlag: j['safety_flag'] as bool,
    tooShort: j['d_note'] == 'too_short',
    mood: j['mood'] as String?,
  );

  final String id;
  final String text;
  final DiaryLanguage language;
  final List<String> topics;

  /// true → show the help message before anything else (FR2.6, rule 3).
  final bool safetyFlag;

  /// The text was too short or unclear for the model: D is left out of the
  /// score (weights re-balanced over the answers and habits).
  final bool tooShort;

  /// calm / ordinary / stressed (null: too short, or saved before moods).
  final String? mood;
}

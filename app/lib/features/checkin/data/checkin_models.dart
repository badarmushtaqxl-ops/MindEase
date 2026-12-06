import 'package:flutter/widgets.dart';

import '../../../core/models/stress_level.dart';

export '../../../core/models/stress_level.dart';

/// The three languages a question can be shown in (MASTER-PLAN §11.1).
enum QuestionLanguage {
  en('en'),
  ur('ur'),
  urLatn('ur_latn');

  const QuestionLanguage(this.apiCode);

  /// The code the backend uses ("shown_language").
  final String apiCode;

  static QuestionLanguage fromApi(String? code) => values.firstWhere(
    (l) => l.apiCode == code,
    orElse: () => QuestionLanguage.en,
  );

  /// Locale for the screen's own words (Back, Next, …).
  Locale get locale => switch (this) {
    QuestionLanguage.en => const Locale('en'),
    QuestionLanguage.ur => const Locale('ur'),
    QuestionLanguage.urLatn => const Locale.fromSubtags(
      languageCode: 'ur',
      scriptCode: 'Latn',
    ),
  };

  /// Only Urdu script is right-to-left; Roman Urdu is written left-to-right.
  TextDirection get direction =>
      this == QuestionLanguage.ur ? TextDirection.rtl : TextDirection.ltr;
}

/// One text in all three languages.
class Texts {
  const Texts({required this.en, required this.ur, required this.urLatn});

  factory Texts.fromJson(Map<String, dynamic> j) => Texts(
    en: j['en'] as String,
    ur: j['ur'] as String,
    urLatn: j['ur_latn'] as String,
  );

  final String en;
  final String ur;
  final String urLatn;

  String of(QuestionLanguage l) => switch (l) {
    QuestionLanguage.en => en,
    QuestionLanguage.ur => ur,
    QuestionLanguage.urLatn => urLatn,
  };
}

class CheckinQuestion {
  const CheckinQuestion({
    required this.position,
    required this.id,
    required this.area,
    required this.text,
  });

  factory CheckinQuestion.fromJson(Map<String, dynamic> j) => CheckinQuestion(
    position: j['position'] as int,
    id: j['question_id'] as String,
    area: j['area'] as String,
    text: Texts.fromJson(Map<String, dynamic>.from(j['text'] as Map)),
  );

  final int position;
  final String id;
  final String area;
  final Texts text;
}

class AnswerOption {
  const AnswerOption({required this.value, required this.label});

  factory AnswerOption.fromJson(Map<String, dynamic> j) => AnswerOption(
    value: j['value'] as int,
    label: Texts.fromJson(Map<String, dynamic>.from(j['label'] as Map)),
  );

  final int value;
  final Texts label;
}

/// Today's check-in as returned by POST /api/v1/checkins/today.
class Checkin {
  const Checkin({
    required this.assessmentId,
    required this.language,
    required this.questions,
    required this.options,
    required this.answers,
    this.written = const {},
  });

  factory Checkin.fromJson(Map<String, dynamic> j) => Checkin(
    assessmentId: j['assessment_id'] as String,
    language: QuestionLanguage.fromApi(j['language'] as String?),
    questions: [
      for (final q in j['questions'] as List)
        CheckinQuestion.fromJson(Map<String, dynamic>.from(q as Map)),
    ],
    options: [
      for (final o in j['answer_options'] as List)
        AnswerOption.fromJson(Map<String, dynamic>.from(o as Map)),
    ],
    answers: {
      for (final e in (j['answers'] as Map).entries)
        e.key as String: e.value as int,
    },
    written: {
      for (final e in ((j['written'] ?? const {}) as Map).entries)
        e.key as String: e.value as String,
    },
  );

  final String assessmentId;

  /// The student's profile language: used until they pick one on the switch.
  final QuestionLanguage language;
  final List<CheckinQuestion> questions;
  final List<AnswerOption> options;

  /// Answers saved earlier (when a check-in is resumed).
  final Map<String, int> answers;

  /// Own words saved earlier with written answers (question id → text).
  final Map<String, String> written;
}

enum CheckinStatus { notStarted, draft, submitted }

/// GET /api/v1/checkins/today — read-only.
class TodayStatus {
  const TodayStatus({
    required this.status,
    required this.assessmentId,
    required this.answered,
    required this.total,
    this.submittedToday = 0,
    this.dayResultId,
  });

  factory TodayStatus.fromJson(Map<String, dynamic> j) => TodayStatus(
    status: switch (j['status']) {
      'draft' => CheckinStatus.draft,
      'submitted' => CheckinStatus.submitted,
      _ => CheckinStatus.notStarted,
    },
    assessmentId: j['assessment_id'] as String?,
    answered: j['answered'] as int,
    total: j['total'] as int,
    submittedToday: j['submitted_today'] as int? ?? 0,
    dayResultId: j['day_result_id'] as String?,
  );

  final CheckinStatus status;

  /// Today's LATEST attempt (may be an unfinished one).
  final String? assessmentId;
  final int answered;
  final int total;

  /// Attempts finished today.
  final int submittedToday;

  /// The attempt that counts for today: the latest finished one.
  final String? dayResultId;
}

/// One finished attempt in "My past check-ins".
class HistoryItem {
  const HistoryItem({
    required this.assessmentId,
    required this.submittedAt,
    required this.attempt,
    required this.qScore,
    required this.level,
    required this.countsForDay,
  });

  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
    assessmentId: j['assessment_id'] as String,
    submittedAt: DateTime.parse(j['submitted_at'] as String).toLocal(),
    attempt: j['attempt'] as int,
    qScore: (j['q_score'] as num).toDouble(),
    level: StressLevel.values.byName(j['level'] as String),
    countsForDay: j['counts_for_day'] as bool,
  );

  final String assessmentId;
  final DateTime submittedAt;
  final int attempt;
  final double qScore;
  final StressLevel level;

  /// The latest attempt of its day: the one used for that day's result.
  final bool countsForDay;
}

/// Today's diary as shown on the review screen (from GET /api/v1/diary).
class TodayDiaryPreview {
  const TodayDiaryPreview({required this.text, required this.topics});

  factory TodayDiaryPreview.fromJson(Map<String, dynamic> j) =>
      TodayDiaryPreview(
        text: j['text'] as String,
        topics: [
          for (final t in (j['topics'] as List? ?? const [])) t as String,
        ],
      );

  final String text;
  final List<String> topics;
}

/// POST …/answers/{qid}/suggest — nothing is saved by this call.
class OptionSuggestion {
  const OptionSuggestion({required this.safetyFlag, required this.option});

  factory OptionSuggestion.fromJson(Map<String, dynamic> j) => OptionSuggestion(
    safetyFlag: j['safety_flag'] as bool,
    option: j['suggested_option'] as int?,
  );

  /// true → show the help message FIRST.
  final bool safetyFlag;

  /// 1–5, or null when the model is unavailable → the student picks.
  final int? option;
}


/// The combined result of a check-in (POST /api/v1/checkins/{id}/result):
/// questionnaire + diary + habits, level by the backend's fixed rules.
class CombinedResult {
  const CombinedResult({
    required this.resultId,
    required this.finalScore,
    required this.level,
  });

  factory CombinedResult.fromJson(Map<String, dynamic> j) => CombinedResult(
    resultId: j['result_id'] as String,
    finalScore: (j['final_score'] as num).toDouble(),
    level: StressLevel.values.byName(j['level'] as String),
  );

  final String resultId;
  final double finalScore;
  final StressLevel level;
}

/// The questionnaire part of a submitted check-in. The level comes from the
/// backend's fixed rules — the app never calculates it (CLAUDE.md rule 5).
class QuestionnaireResult {
  const QuestionnaireResult({
    required this.assessmentId,
    required this.qScore,
    required this.raw,
    required this.level,
  });

  factory QuestionnaireResult.fromJson(Map<String, dynamic> j) =>
      QuestionnaireResult(
        assessmentId: j['assessment_id'] as String,
        qScore: (j['q_score'] as num).toDouble(),
        raw: j['raw'] as int,
        level: StressLevel.values.byName(j['level'] as String),
      );

  final String assessmentId;
  final double qScore;
  final int raw;
  final StressLevel level;
}

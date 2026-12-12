/// Text in the three languages the backend sends: en, ur, ur_latn.
class I18n {
  const I18n(this._t);

  factory I18n.fromJson(Object? j) => I18n(
    j == null
        ? const {}
        : {
            for (final e in (j as Map).entries)
              e.key as String: e.value as String,
          },
  );

  final Map<String, String> _t;

  bool get isEmpty => _t.isEmpty;

  String of(String lang) => _t[lang] ?? _t['en'] ?? '';
}

class ExplanationPiece {
  const ExplanationPiece({
    required this.key,
    required this.label,
    required this.phi,
  });

  factory ExplanationPiece.fromJson(Map<String, dynamic> j) => ExplanationPiece(
    key: j['key'] as String,
    label: I18n.fromJson(j['label_i18n']),
    phi: (j['phi'] as num).toDouble(),
  );

  final String key;
  final I18n label;

  /// SHAP value: points this piece added (+) or took away (−) vs the reference.
  final double phi;
}

class ExplanationReason {
  const ExplanationReason({required this.text, required this.action});

  factory ExplanationReason.fromJson(Map<String, dynamic> j) =>
      ExplanationReason(
        text: I18n.fromJson(j['text_i18n']),
        action: I18n.fromJson(j['action_i18n']),
      );

  final I18n text;
  final I18n action;
}

class DiaryWord {
  const DiaryWord({required this.word, required this.raised});

  factory DiaryWord.fromJson(Map<String, dynamic> j) =>
      DiaryWord(word: j['word'] as String, raised: j['effect'] == 'raised');

  final String word;
  final bool raised;
}

/// GET /api/v1/results/{id}/explanation — saved once, shown exactly as saved.
class Explanation {
  const Explanation({
    required this.finalScore,
    required this.level,
    required this.pieces,
    required this.headline,
    required this.referenceNote,
    required this.reasons,
    required this.helped,
    required this.diaryWords,
    required this.diaryRaisedLine,
    required this.diaryLoweredLine,
    this.diaryEffect = const I18n({}),
  });

  factory Explanation.fromJson(Map<String, dynamic> j) {
    final e = Map<String, dynamic>.from(j['explanation'] as Map);
    final d = Map<String, dynamic>.from((j['diary_words'] ?? const {}) as Map);
    return Explanation(
      finalScore: (e['final_score'] as num).toDouble(),
      level: e['level'] as String,
      pieces: [
        for (final p in e['pieces'] as List)
          ExplanationPiece.fromJson(Map<String, dynamic>.from(p as Map)),
      ],
      headline: I18n.fromJson(e['headline_i18n']),
      referenceNote: I18n.fromJson(e['reference_note_i18n']),
      reasons: [
        for (final r in e['reasons'] as List)
          ExplanationReason.fromJson(Map<String, dynamic>.from(r as Map)),
      ],
      helped: I18n.fromJson(e['helped_i18n']),
      diaryWords: [
        for (final w in (d['words'] ?? const []) as List)
          DiaryWord.fromJson(Map<String, dynamic>.from(w as Map)),
      ],
      diaryRaisedLine: I18n.fromJson(d['raised_line_i18n']),
      diaryLoweredLine: I18n.fromJson(d['lowered_line_i18n']),
      diaryEffect: I18n.fromJson(e['diary_effect_i18n']),
    );
  }

  final double finalScore;
  final String level;
  final List<ExplanationPiece> pieces;
  final I18n headline;
  final I18n referenceNote;
  final List<ExplanationReason> reasons;
  final I18n helped;
  final List<DiaryWord> diaryWords;
  final I18n diaryRaisedLine;
  final I18n diaryLoweredLine;

  /// "Your diary sounded calm, so it lowered your score." (or raised / an
  /// ordinary day); empty without a diary or for results saved before it.
  final I18n diaryEffect;
}

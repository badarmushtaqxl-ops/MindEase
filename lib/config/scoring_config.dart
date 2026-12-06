// lib/config/scoring_config.dart
// MindEase – Rule-based Stress Detection Engine (Module 3)
// Mirrors scoringConfig.ts + diaryNlp.ts with English, Roman Urdu, and Urdu lexicons.

class ScoringWeights {
  static const double questionnaire = 0.40;
  static const double diary = 0.25;
  static const double sleep = 0.15;
  static const double screenTime = 0.10;
  static const double steps = 0.10;
}

/// Configurable category thresholds (project-defined estimates, not clinical diagnoses):
/// - Low: 0–33
/// - Moderate: 34–66
/// - High: 67–100
class ScoringThresholds {
  static const int lowMax = 33;
  static const int moderateMin = 34;
  static const int moderateMax = 66;
  static const int highMin = 67;
}

/// Validates sleep duration in hours (0.0 to 24.0). Returns an error message or null.
String? validateSleepHours(double? hours) {
  if (hours == null || hours.isNaN || hours.isInfinite) {
    return 'Please enter a valid number of sleep hours.';
  }
  if (hours < 0 || hours > 24) {
    return 'Sleep duration must be between 0 and 24 hours.';
  }
  return null;
}

/// Validates screen time hours (0..24) and minutes (0..59). Returns an error message or null.
String? validateScreenTimeHoursAndMinutes(int? hours, int? minutes) {
  if (hours == null || minutes == null) {
    return 'Please enter valid screen time hours and minutes.';
  }
  if (hours < 0 || hours > 24) {
    return 'Screen time hours must be between 0 and 24.';
  }
  if (minutes < 0 || minutes > 59) {
    return 'Screen time minutes must be between 0 and 59.';
  }
  if (hours == 24 && minutes > 0) {
    return 'Total daily screen time cannot exceed 24 hours.';
  }
  return null;
}

/// Validates daily step count (non-negative whole number, up to 100,000). Returns an error message or null.
String? validateStepCount(int? steps) {
  if (steps == null) {
    return 'Please enter a valid whole number of steps.';
  }
  if (steps < 0 || steps > 100000) {
    return 'Daily steps must be between 0 and 100,000.';
  }
  return null;
}

/// Piecewise linear sleep sub-score (0–100, higher = stronger stress-related signal):
/// - <= 3h: 100, 3h..5h: linear 100..90, 5h..7h: linear 90..10
/// - 7h..8h: 10 (optimal range), 8h..10h: linear 10..30, >10h: 35
int calculateSleepSubScore(double hours) {
  if (hours <= 3.0) return 100;
  if (hours < 5.0) {
    final factor = (5.0 - hours) / (5.0 - 3.0);
    return (90 + factor * 10).round().clamp(90, 100);
  }
  if (hours == 5.0) return 90;
  if (hours >= 7.0 && hours <= 8.0) return 10;
  if (hours > 5.0 && hours < 7.0) {
    final factor = (hours - 5.0) / (7.0 - 5.0);
    return (90 - factor * 80).round();
  }
  if (hours > 8.0 && hours <= 10.0) {
    final factor = (hours - 8.0) / 2.0;
    return (10 + factor * 20).round();
  }
  return 35;
}

int calculateScreenTimeSubScore(double hours) {
  if (hours <= 2.5) return 10;
  if (hours >= 8.0) return 90;
  final factor = (hours - 2.5) / (8.0 - 2.5);
  return (10 + factor * 80).round();
}

int calculateStepsSubScore(int steps) {
  if (steps <= 2000) return 90;
  if (steps >= 10000) return 10;
  final factor = (steps - 2000) / (10000 - 2000);
  return (90 - factor * 80).round();
}

// Whole-word lexicon matching (English + Roman Urdu + Urdu) matching diaryNlp.ts
const _stressWords = <String>{
  // English
  'exhausted', 'anxious', 'overwhelmed', 'deadline', 'fail', 'panic',
  'tired', 'worried', 'pressure', 'stressed', 'struggling', 'nervous',
  'depressed', 'sad', 'scared', 'fatigued', 'hopeless', 'burnout',
  // Roman Urdu
  'pareshan', 'thaka', 'thakawat', 'dabao', 'ghabrahat', 'udaas',
  'mushkil', 'tenshon', 'tension', 'bechain', 'dar', 'nakam', 'bojh',
  'neend', 'rona', 'tang', 'mayoos',
  // Urdu
  'پریشان', 'تھکاوٹ', 'دباؤ', 'گھبراہٹ', 'اداس', 'مشکل', 'تناؤ',
  'بےچین', 'خوف', 'ناکام', 'بوجھ', 'مایوس', 'تھکا', 'غمگین',
};

const _calmWords = <String>{
  // English
  'happy', 'calm', 'relaxed', 'good', 'proud', 'rested', 'fine',
  'enjoyed', 'peaceful', 'great', 'confident', 'relieved', 'optimistic',
  'hopeful', 'grateful', 'healthy', 'productive', 'content',
  // Roman Urdu
  'khush', 'sukoon', 'pur', 'behtar', 'achha', 'acha', 'theek',
  'mutmain', 'shukar', 'taza', 'himmat', 'umeed', 'mazboot', 'aasan',
  // Urdu
  'خوش', 'سکون', 'بہتر', 'اچھا', 'ٹھیک', 'مطمئن', 'شکر', 'تازہ',
  'ہمت', 'امید', 'مضبوط', 'پُرسکون', 'آسان',
};

/// Whole-word ratio scorer: round(s / (s + c) * 100), returning 50 when neutral/empty.
int diaryStressScore(String text) {
  if (text.trim().isEmpty) return 50;
  final words = text
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{N}_]+', unicode: true))
      .where((w) => w.isNotEmpty)
      .toList();
  final s = words.where(_stressWords.contains).length;
  final c = words.where(_calmWords.contains).length;
  if (s + c == 0) return 50;
  return ((s / (s + c)) * 100).round();
}

class FactorSubScore {
  final String name;
  final String key;
  final String value;
  final int subScore;
  final double originalWeight;
  final double effectiveWeight;
  final bool skipped;

  const FactorSubScore({
    required this.name,
    required this.key,
    required this.value,
    required this.subScore,
    required this.originalWeight,
    required this.effectiveWeight,
    required this.skipped,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'key': key,
        'value': value,
        'subScore': subScore,
        'originalWeight': originalWeight,
        'effectiveWeight': effectiveWeight,
        'skipped': skipped,
      };
}

class CompoundStressResult {
  final int finalScore;
  final String category; // 'Low' | 'Moderate' | 'High'
  final Map<String, FactorSubScore> subScores;
  final List<String> xaiExplanations;
  final DateTime? assessedAt;

  const CompoundStressResult({
    required this.finalScore,
    required this.category,
    required this.subScores,
    required this.xaiExplanations,
    this.assessedAt,
  });

  Map<String, dynamic> subScoresJson() =>
      subScores.map((k, v) => MapEntry(k, v.toJson()));
}

/// Returns a calm, non-clinical summary explanation for the student.
String stressSummaryExplanation(CompoundStressResult result) {
  final contributing = result.subScores.values
      .where((f) => !f.skipped && f.subScore >= 50)
      .map((f) => f.name.toLowerCase())
      .toList();

  final buffer = StringBuffer(
      'Your current stress indication is ${result.category} (${result.finalScore}/100). ');
  if (contributing.isNotEmpty) {
    final joined = contributing.length == 1
        ? contributing.first
        : '${contributing.sublist(0, contributing.length - 1).join(', ')} and ${contributing.last}';
    buffer.write('Your $joined patterns may be contributing to this result. ');
  } else {
    buffer.write('Your tracked habits and check-in indicators look steady. ');
  }

  switch (result.category) {
    case 'High':
      buffer.write(
          'Consider taking a mindful break, prioritizing rest, and reaching out to a campus counsellor if you would like support.');
      break;
    case 'Moderate':
      buffer.write(
          'Consider taking a short break and maintaining a regular sleep and movement routine.');
      break;
    default:
      buffer.write(
          'Keep up your balanced daily routine and continue checking in regularly.');
      break;
  }
  return buffer.toString();
}

/// Returns practical, non-clinical recommended next actions based on active factors.
List<String> recommendedNextActions(CompoundStressResult result) {
  final actions = <String>[];
  final sleep = result.subScores['sleep'];
  final screen = result.subScores['screenTime'];
  final steps = result.subScores['steps'];

  if (sleep != null && !sleep.skipped && sleep.subScore >= 50) {
    actions.add('Aim for a consistent 7–8 hour sleep window tonight.');
  }
  if (screen != null && !screen.skipped && screen.subScore >= 50) {
    actions.add('Try a 20-minute screen-free break before bed.');
  }
  if (steps != null && !steps.skipped && steps.subScore >= 50) {
    actions.add('Take a short 10–15 minute walk to reset your energy.');
  }
  if (result.category == 'High') {
    actions.add(
        'Try a guided breathing exercise or book a session with a campus counsellor.');
  } else if (result.category == 'Moderate') {
    actions
        .add('Explore a calming audio or breathing exercise in the Library.');
  } else {
    actions.add('Maintain your current routine and log again tomorrow.');
  }
  return actions;
}

String categoryFromScore(int score) {
  if (score >= ScoringThresholds.highMin) return 'High';
  if (score >= ScoringThresholds.moderateMin) return 'Moderate';
  return 'Low';
}

/// Dynamic Rule-based Stress Fusion Engine.
/// Returns null if EVERY input is skipped/absent (no fake score of 30).
CompoundStressResult? calculateCompoundStress({
  double? sleepHours,
  double? screenTimeHours,
  int? stepCount,
  int? questionnaireScore,
  int? diarySentimentScore,
}) {
  final activeItems = <Map<String, dynamic>>[];
  final allSubScores = <String, FactorSubScore>{};

  if (questionnaireScore != null) {
    activeItems.add({
      'key': 'questionnaire',
      'name': 'Questionnaire (PSS)',
      'value': '$questionnaireScore/100',
      'subScore': questionnaireScore.clamp(0, 100),
      'weight': ScoringWeights.questionnaire,
    });
  }

  if (diarySentimentScore != null) {
    activeItems.add({
      'key': 'diary',
      'name': 'Journal Reflection',
      'value': '$diarySentimentScore/100',
      'subScore': diarySentimentScore.clamp(0, 100),
      'weight': ScoringWeights.diary,
    });
  }

  if (sleepHours != null) {
    final s = calculateSleepSubScore(sleepHours);
    activeItems.add({
      'key': 'sleep',
      'name': 'Sleep Regularity',
      'value': '${sleepHours}h',
      'subScore': s,
      'weight': ScoringWeights.sleep,
    });
  }

  if (screenTimeHours != null) {
    final s = calculateScreenTimeSubScore(screenTimeHours);
    activeItems.add({
      'key': 'screenTime',
      'name': 'Digital Screen Time',
      'value': '${screenTimeHours}h',
      'subScore': s,
      'weight': ScoringWeights.screenTime,
    });
  }

  if (stepCount != null) {
    final s = calculateStepsSubScore(stepCount);
    activeItems.add({
      'key': 'steps',
      'name': 'Physical Steps',
      'value': '$stepCount steps',
      'subScore': s,
      'weight': ScoringWeights.steps,
    });
  }

  if (activeItems.isEmpty) {
    return null;
  }

  final totalActiveWeight = activeItems.fold<double>(
    0,
    (acc, item) => acc + (item['weight'] as double),
  );

  double finalScoreSum = 0;
  final xaiExplanations = <String>[];

  for (final item in activeItems) {
    final effectiveWeight = (item['weight'] as double) / totalActiveWeight;
    final subScore = item['subScore'] as int;
    finalScoreSum += subScore * effectiveWeight;

    allSubScores[item['key'] as String] = FactorSubScore(
      name: item['name'] as String,
      key: item['key'] as String,
      value: item['value'] as String,
      subScore: subScore,
      originalWeight: item['weight'] as double,
      effectiveWeight: double.parse((effectiveWeight * 100).toStringAsFixed(1)),
      skipped: false,
    );

    if (subScore >= 70) {
      xaiExplanations.add(
        'High stress detected in ${item['name']} (${item['value']}), contributing ${(effectiveWeight * 100).toStringAsFixed(0)}% to overall score.',
      );
    } else if (subScore <= 30) {
      xaiExplanations.add(
        '${item['name']} (${item['value']}) is in a healthy range, actively stabilizing your score.',
      );
    }
  }

  final allKeys = {
    'questionnaire': ScoringWeights.questionnaire,
    'diary': ScoringWeights.diary,
    'sleep': ScoringWeights.sleep,
    'screenTime': ScoringWeights.screenTime,
    'steps': ScoringWeights.steps,
  };
  final skippedNames = {
    'questionnaire': 'Questionnaire (PSS)',
    'diary': 'Journal Reflection',
    'sleep': 'Sleep Regularity',
    'screenTime': 'Digital Screen Time',
    'steps': 'Physical Steps',
  };
  allKeys.forEach((k, w) {
    if (!allSubScores.containsKey(k)) {
      allSubScores[k] = FactorSubScore(
        name: skippedNames[k]!,
        key: k,
        value: 'Skipped',
        subScore: 0,
        originalWeight: w,
        effectiveWeight: 0,
        skipped: true,
      );
    }
  });

  final finalScore = finalScoreSum.round();
  final category = categoryFromScore(finalScore);

  return CompoundStressResult(
    finalScore: finalScore,
    category: category,
    subScores: allSubScores,
    xaiExplanations: xaiExplanations.isNotEmpty
        ? xaiExplanations
        : ['Lifestyle indicators are evenly balanced.'],
    assessedAt: DateTime.now().toLocal(),
  );
}

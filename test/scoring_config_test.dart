import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/config/scoring_config.dart';

void main() {
  group('MindEase stress scoring', () {
    test('returns null when every input is skipped', () {
      expect(calculateCompoundStress(), isNull);
    });

    test('does not include skipped habits as zero-valued stress inputs', () {
      final result = calculateCompoundStress(questionnaireScore: 50);
      expect(result, isNotNull);
      expect(result!.finalScore, 50);
      expect(result.subScores['sleep']!.skipped, isTrue);
      expect(result.subScores['screenTime']!.skipped, isTrue);
      expect(result.subScores['steps']!.skipped, isTrue);
      expect(result.subScores['questionnaire']!.effectiveWeight, 100);
    });

    test('renormalizes weights across the inputs that are actually present',
        () {
      final result = calculateCompoundStress(
        questionnaireScore: 50,
        sleepHours: 7,
      );
      expect(result, isNotNull);
      expect(result!.finalScore, 39);
      expect(result.subScores['questionnaire']!.effectiveWeight,
          closeTo(72.7, 0.1));
      expect(result.subScores['sleep']!.effectiveWeight, closeTo(27.3, 0.1));
    });

    test('uses expected sleep score boundaries', () {
      expect(calculateSleepSubScore(5), 90);
      expect(calculateSleepSubScore(7), 10);
      expect(calculateSleepSubScore(8), 10);
    });

    test('uses expected screen-time and activity score boundaries', () {
      expect(calculateScreenTimeSubScore(2.5), 10);
      expect(calculateScreenTimeSubScore(8), 90);
      expect(calculateStepsSubScore(2000), 90);
      expect(calculateStepsSubScore(10000), 10);
    });

    test('diary lexicon recognizes distress and calm language', () {
      expect(diaryStressScore('I feel exhausted and anxious'), 100);
      expect(diaryStressScore('I feel calm and relaxed'), 0);
      expect(diaryStressScore('A neutral sentence'), 50);
    });
  });
}

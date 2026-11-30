// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get notDiagnosis =>
      'MindEase gives general support and is not a medical diagnosis.';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get checkinTitle => 'Today\'s check-in';

  @override
  String get checkinIntro => '10 quick questions, about 2 minutes';

  @override
  String get checkinStart => 'Start';

  @override
  String get checkinContinue => 'Continue';

  @override
  String checkinProgressSoFar(int answered, int total) {
    return '$answered of $total answered';
  }

  @override
  String get checkinDoneTitle => 'Done for today';

  @override
  String get checkinDoneBody =>
      'You have finished today\'s questions. Come back tomorrow for a new set.';

  @override
  String get checkinSeeResult => 'See my result';

  @override
  String checkinProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get checkinInstruction => 'Think about how you have felt recently.';

  @override
  String get checkinLanguageLabel => 'Question language';

  @override
  String get checkinLangEn => 'EN';

  @override
  String get checkinLangUr => 'اردو';

  @override
  String get checkinLangRoman => 'Roman';

  @override
  String get checkinShowAllThree => 'Show all three';

  @override
  String get checkinBack => 'Back';

  @override
  String get checkinNext => 'Next';

  @override
  String get checkinReviewAction => 'Review answers';

  @override
  String get checkinSaving => 'Saving…';

  @override
  String get checkinSaveFailed =>
      'Your answer was not saved. Please check your connection and try again.';

  @override
  String get checkinReviewTitle => 'Review your answers';

  @override
  String get checkinReviewHint => 'Tap an answer to change it.';

  @override
  String get checkinNotAnswered => 'Not answered';

  @override
  String get checkinSubmit => 'Submit';

  @override
  String checkinSubmitBlocked(int total) {
    return 'Please answer all $total questions first.';
  }

  @override
  String get checkinResultTitle => 'Your questionnaire result';

  @override
  String get checkinResultScore => 'Questionnaire score';

  @override
  String get checkinResultOutOf => 'out of 100';

  @override
  String get checkinResultLevel => 'Estimated stress level';

  @override
  String get checkinResultOnlyQuestions =>
      'Based on your 10 answers only. Your full result with diary and habits comes next.';

  @override
  String get checkinFinish => 'Done';

  @override
  String get levelLow => 'Low';

  @override
  String get levelModerate => 'Moderate';

  @override
  String get levelHigh => 'High';
}

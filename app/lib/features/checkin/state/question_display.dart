import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/checkin_models.dart';

/// How questions are shown: the language picked on the EN | اردو | Roman
/// switch and whether "Show all three" is on. Remembered on the device.
class QuestionDisplay {
  const QuestionDisplay({this.language, this.showAll = false});

  /// null = the student has not picked one yet → use the profile language.
  final QuestionLanguage? language;
  final bool showAll;

  QuestionLanguage languageOr(QuestionLanguage fallback) =>
      language ?? fallback;
}

class QuestionDisplayController extends Notifier<QuestionDisplay> {
  static const languageKey = 'checkin.question_language';
  static const showAllKey = 'checkin.show_all_three';

  @override
  QuestionDisplay build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getString(languageKey);
    return QuestionDisplay(
      language: saved == null ? null : QuestionLanguage.fromApi(saved),
      showAll: prefs.getBool(showAllKey) ?? false,
    );
  }

  void setLanguage(QuestionLanguage language) {
    state = QuestionDisplay(language: language, showAll: state.showAll);
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setString(languageKey, language.apiCode),
    );
  }

  void setShowAll(bool value) {
    state = QuestionDisplay(language: state.language, showAll: value);
    unawaited(ref.read(sharedPreferencesProvider).setBool(showAllKey, value));
  }
}

final questionDisplayProvider =
    NotifierProvider<QuestionDisplayController, QuestionDisplay>(
      QuestionDisplayController.new,
    );

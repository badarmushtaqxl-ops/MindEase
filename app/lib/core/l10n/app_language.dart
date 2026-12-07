import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// The app's own language (Profile → Language): English, Urdu (right to
/// left) or Roman Urdu. null = follow the phone.
enum AppLanguage {
  en(Locale('en')),
  ur(Locale('ur')),
  urLatn(Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn'));

  const AppLanguage(this.locale);

  final Locale locale;

  /// en / ur / ur_latn — the codes the backend uses for content.
  String get code => switch (this) {
    AppLanguage.en => 'en',
    AppLanguage.ur => 'ur',
    AppLanguage.urLatn => 'ur_latn',
  };

  static AppLanguage of(Locale locale) => locale.languageCode != 'ur'
      ? AppLanguage.en
      : (locale.scriptCode == 'Latn' ? AppLanguage.urLatn : AppLanguage.ur);
}

class AppLanguageController extends Notifier<AppLanguage?> {
  static const prefsKey = 'app_language';

  @override
  AppLanguage? build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(prefsKey);
    return AppLanguage.values.where((l) => l.name == saved).firstOrNull;
  }

  void set(AppLanguage language) {
    state = language;
    unawaited(
      ref.read(sharedPreferencesProvider).setString(prefsKey, language.name),
    );
  }
}

final appLanguageProvider =
    NotifierProvider<AppLanguageController, AppLanguage?>(
      AppLanguageController.new,
    );

/// Picks the text for the current app language from a backend map
/// {"en", "ur", "ur_latn"}; English when that language is missing.
String pickText(Map<String, String> texts, Locale locale) =>
    texts[AppLanguage.of(locale).code] ?? texts['en'] ?? '';

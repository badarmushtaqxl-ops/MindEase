import 'package:flutter/material.dart';

import '../../data/checkin_models.dart';

/// Shows [child] in the chosen question language: the screen's own words
/// (Back, Next, …) come from that locale's l10n file, and the layout is
/// right-to-left for Urdu, left-to-right for English and Roman Urdu.
class QuestionLanguageScope extends StatelessWidget {
  const QuestionLanguageScope({
    super.key,
    required this.language,
    required this.child,
  });

  final QuestionLanguage language;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Localizations.override(
      context: context,
      locale: language.locale,
      // Localizations picks RTL for every "ur" locale; Roman Urdu is LTR.
      child: Directionality(textDirection: language.direction, child: child),
    );
  }
}

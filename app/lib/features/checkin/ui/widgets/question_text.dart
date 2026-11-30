import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/checkin_models.dart';

/// Text in one language with the right font and direction: Urdu is
/// right-to-left in Noto Nastaliq Urdu; English and Roman Urdu left-to-right.
class LanguageText extends StatelessWidget {
  const LanguageText(
    this.text, {
    super.key,
    required this.language,
    this.style,
  });

  final String text;
  final QuestionLanguage language;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final isUrdu = language == QuestionLanguage.ur;
    return Directionality(
      textDirection: language.direction,
      child: SizedBox(
        width: double.infinity,
        child: Text(
          text,
          style: isUrdu ? AppTheme.urdu(style) : style,
          textAlign: TextAlign.start,
        ),
      ),
    );
  }
}

/// The question in the chosen language, or — with "Show all three" — in
/// English, Urdu and Roman Urdu under each other.
class QuestionText extends StatelessWidget {
  const QuestionText({
    super.key,
    required this.texts,
    required this.language,
    required this.showAll,
  });

  final Texts texts;
  final QuestionLanguage language;
  final bool showAll;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge
        ?.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600);
    if (!showAll) {
      return LanguageText(
        texts.of(language),
        key: const ValueKey('question-text'),
        language: language,
        style: style,
      );
    }

    final l10n = AppLocalizations.of(context);
    final tags = {
      QuestionLanguage.en: l10n.checkinLangEn,
      QuestionLanguage.ur: l10n.checkinLangUr,
      QuestionLanguage.urLatn: l10n.checkinLangRoman,
    };
    final small = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: AppColors.text);
    return Column(
      key: const ValueKey('question-all-three'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final l in QuestionLanguage.values) ...[
          if (l != QuestionLanguage.en) const Divider(height: 24),
          Text(
            tags[l]!,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: l == language ? AppColors.primary : AppColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          LanguageText(
            texts.of(l),
            language: l,
            style: l == language ? style : small,
          ),
        ],
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/checkin_models.dart';
import '../../state/question_display.dart';

/// EN | اردو | Roman switch and the "Show all three" toggle (top of the
/// question screen). The choice is remembered on the device.
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key, required this.language});

  /// The language in use now (saved choice, or the profile language).
  final QuestionLanguage language;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final display = ref.watch(questionDisplayProvider);
    final controller = ref.read(questionDisplayProvider.notifier);

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Always EN | اردو | Roman from left to right, whatever the page direction.
        Directionality(
          textDirection: TextDirection.ltr,
          child: SegmentedButton<QuestionLanguage>(
            key: const ValueKey('language-switch'),
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment(
                value: QuestionLanguage.en,
                label: Text(l10n.checkinLangEn),
                tooltip: l10n.checkinLanguageLabel,
              ),
              ButtonSegment(
                value: QuestionLanguage.ur,
                label: Text(
                  l10n.checkinLangUr,
                  style: AppTheme.urdu(null).copyWith(height: 1.2),
                ),
              ),
              ButtonSegment(
                value: QuestionLanguage.urLatn,
                label: Text(l10n.checkinLangRoman),
              ),
            ],
            selected: {language},
            onSelectionChanged: (s) => controller.setLanguage(s.first),
          ),
        ),
        FilterChip(
          key: const ValueKey('show-all-three'),
          label: Text(l10n.checkinShowAllThree),
          selected: display.showAll,
          onSelected: controller.setShowAll,
        ),
      ],
    );
  }
}

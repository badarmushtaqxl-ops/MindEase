import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

/// The help message (MASTER-PLAN §18.3). Shown as a full sheet that the
/// student must close by hand — no tap outside, no swipe down. Shown BEFORE
/// anything else when a diary entry or a written answer raises the safety
/// flag. [locale] / [direction]: the language the student wrote in.
Future<void> showHelpSheet(
  BuildContext context, {
  required Locale locale,
  required TextDirection direction,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Localizations.override(
      context: sheetContext,
      locale: locale,
      child: Directionality(textDirection: direction, child: const HelpSheet()),
    ),
  );
}

class HelpSheet extends StatelessWidget {
  const HelpSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    Widget point(IconData icon, String line) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(line, style: text.bodyLarge)),
        ],
      ),
    );

    return SingleChildScrollView(
      key: const ValueKey('help-sheet'),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.favorite_rounded,
            size: 40,
            color: AppColors.primary,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.helpTitle,
            style: text.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          point(Icons.people_alt_outlined, l10n.helpTrusted),
          point(Icons.support_agent_rounded, l10n.helpCounselor),
          point(Icons.phone_in_talk_outlined, l10n.helpHelpline),
          point(Icons.emergency_outlined, l10n.helpEmergency),
          Text(
            l10n.helpNotEmergency,
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const ValueKey('help-close'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.helpClose),
          ),
        ],
      ),
    );
  }
}

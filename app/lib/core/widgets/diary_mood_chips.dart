import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/topic_labels.dart';
import '../theme/app_colors.dart';

/// The diary's chips by mood (DECISIONS 2026-12-12): a green "No stress
/// noticed" chip for a calm day (+ the good things found), a grey "An
/// ordinary day" chip, the stress topics ("General stress" only here) for a
/// stressed day, and nothing for a diary too short to use.
class DiaryMoodChips extends StatelessWidget {
  const DiaryMoodChips({
    super.key,
    required this.topics,
    required this.mood,
    required this.tooShort,
    this.dense = false,
  });

  final List<String> topics;
  final String? mood;
  final bool tooShort;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final density = dense ? VisualDensity.compact : null;
    Widget moodChip(
      String key,
      String label,
      Color bg,
      Color fg,
      IconData icon,
    ) => Chip(
      key: ValueKey(key),
      avatar: Icon(icon, size: 16, color: fg),
      label: Text(label, style: TextStyle(color: fg)),
      backgroundColor: bg,
      side: BorderSide(color: fg.withValues(alpha: 0.25)),
      visualDensity: density,
    );
    final shown = shownTopics(topics, mood: mood, tooShort: tooShort);
    return Wrap(
      spacing: dense ? 6 : 8,
      runSpacing: dense ? 6 : 8,
      children: [
        if (!tooShort && mood == 'calm')
          moodChip(
            'mood-calm',
            l10n.moodCalm,
            AppColors.bgGreen,
            AppColors.levelLow,
            Icons.spa_outlined,
          ),
        if (!tooShort && mood == 'ordinary')
          moodChip(
            'mood-ordinary',
            l10n.moodOrdinary,
            AppColors.borderLight,
            AppColors.textMid,
            Icons.wb_cloudy_outlined,
          ),
        for (final t in shown)
          Chip(label: Text(topicLabel(l10n, t)), visualDensity: density),
      ],
    );
  }
}

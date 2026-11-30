import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/checkin_models.dart';

/// Level shown with a word and an icon, never by colour alone.
class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.level});

  final StressLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, color, icon) = switch (level) {
      StressLevel.low => (
        l10n.levelLow,
        AppColors.levelLow,
        Icons.sentiment_satisfied_alt_rounded,
      ),
      StressLevel.moderate => (
        l10n.levelModerate,
        AppColors.levelModerate,
        Icons.sentiment_neutral_rounded,
      ),
      StressLevel.high => (
        l10n.levelHigh,
        AppColors.levelHigh,
        Icons.sentiment_dissatisfied_rounded,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

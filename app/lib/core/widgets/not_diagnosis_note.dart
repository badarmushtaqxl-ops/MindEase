import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// CLAUDE.md rule 2: every result, diary and chat screen shows this line.
/// [text] lets the screen pass the translated version (EN / UR / Roman).
class NotDiagnosisNote extends StatelessWidget {
  const NotDiagnosisNote({super.key, this.text = englishText});

  static const englishText =
      'MindEase gives general support and is not a medical diagnosis.';

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 18,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

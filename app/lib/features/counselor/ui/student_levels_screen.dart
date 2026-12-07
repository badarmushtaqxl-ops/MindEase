import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/date_text.dart';
import '../../../core/models/stress_level.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/level_badge.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../data/counselor_api.dart';
import '../state/counselor_providers.dart';

Color levelColor(StressLevel l) => switch (l) {
  StressLevel.low => AppColors.levelLow,
  StressLevel.moderate => AppColors.levelModerate,
  StressLevel.high => AppColors.levelHigh,
};

String levelText(AppLocalizations l10n, StressLevel l) => switch (l) {
  StressLevel.low => l10n.levelLow,
  StressLevel.moderate => l10n.levelModerate,
  StressLevel.high => l10n.levelHigh,
};

/// One shared student: the latest estimated level and the level by day.
/// Nothing else: no diary, no chat, no answers (the backend never sends
/// those to a counselor). Only while the student's consent is active.
class StudentLevelsScreen extends ConsumerWidget {
  const StudentLevelsScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = ref
        .watch(sharedStudentsProvider)
        .value
        ?.where((s) => s.id == studentId)
        .firstOrNull
        ?.name;
    final levels = ref.watch(studentLevelsProvider(studentId));
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AppBar(title: Text(name ?? l10n.cStudent)),
      body: levels.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) => e is ApiException && e.code == 'no_consent'
            ? EmptyView(
                key: const ValueKey('student-not-sharing'),
                message: l10n.cNoLonger,
                icon: Icons.lock_outline_rounded,
              )
            : ErrorView(
                error: e,
                onRetry: () => ref.invalidate(studentLevelsProvider(studentId)),
              ),
        data: (points) => points.isEmpty
            ? EmptyView(message: l10n.cNoResults)
            : _Levels(points: points),
      ),
    );
  }
}

class _Levels extends StatelessWidget {
  const _Levels({required this.points});

  /// Oldest first, one per day.
  final List<LevelPoint> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final latest = points.last;
    final recent = points.length > 14
        ? points.sublist(points.length - 14)
        : points;
    return ListView(
      padding: AppTheme.pagePadding,
      children: [
        AppCard(
          key: const ValueKey('student-latest'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionLabel(l10n.cLatest),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LevelBadge(level: latest.level),
                  Text(
                    '${dateText(context, latest.day)} · '
                    '${l10n.cScore(latest.finalScore.toStringAsFixed(0))}',
                    style: const TextStyle(color: AppColors.textMid),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionLabel(l10n.cLevelsTitle),
              _Bars(points: recent),
              const SizedBox(height: 12),
              for (final p in recent.reversed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 10, color: levelColor(p.level)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(dateText(context, p.day))),
                      Text(
                        '${levelText(l10n, p.level)} · '
                        '${p.finalScore.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.cOnlyLevels,
          style: const TextStyle(fontSize: 12, color: AppColors.textMid),
        ),
        const SizedBox(height: 8),
        NotDiagnosisNote(text: l10n.notDiagnosis),
      ],
    );
  }
}

/// One bar per day (height = final score 0–100, colour = the backend's
/// level, with the word in the list below, never colour alone).
class _Bars extends StatelessWidget {
  const _Bars({required this.points});

  final List<LevelPoint> points;

  @override
  Widget build(BuildContext context) {
    final day = DateFormat('d/M');
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final p in points)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: 4 + 86 * (p.finalScore.clamp(0, 100) / 100),
                      decoration: BoxDecoration(
                        color: levelColor(p.level),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      child: Text(
                        day.format(p.day),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMid,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

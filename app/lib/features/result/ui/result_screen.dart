import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/stress_level.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/stress_gauge.dart';
import '../../result_explain/result_explain.dart';
import '../data/result_api.dart';

/// The end of the daily check-in (Umayya's stress_result_screen + our M5):
/// the combined score and Low / Moderate / High from the backend, "Why this
/// result?" in easy words, what may help now, and — after a High result —
/// "Talk to a counselor". [suggestions]: the M6 suggested content, given by
/// the router so this feature does not depend on the content feature.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({
    super.key,
    this.assessmentId,
    this.resultId,
    this.suggestions,
  }) : assert(assessmentId != null || resultId != null);

  final String? assessmentId;
  final String? resultId;
  final Widget? suggestions;

  ResultKey get _key => (assessmentId: assessmentId, resultId: resultId);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final result = ref.watch(combinedResultProvider(_key));
    final fromCheckin = assessmentId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.resultTitle),
        automaticallyImplyLeading: !fromCheckin,
      ),
      body: result.when(
        loading: () => LoadingView(message: l10n.resultWorking),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(combinedResultProvider(_key)),
        ),
        data: (r) => ListView(
          padding: AppTheme.pagePadding,
          children: [
            AppCard(
              key: const ValueKey('result-card'),
              child: Column(
                children: [
                  Text(
                    l10n.resultHeading,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  StressGauge(
                    score: r.finalScore,
                    level: r.level,
                    outOfLabel: l10n.resultOutOf100,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _levelSentence(l10n, r.level),
                    key: const ValueKey('result-level-sentence'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMid),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _PartsCard(result: r),
            const SizedBox(height: 12),
            WhyThisResultCard(resultId: r.resultId),
            if (r.level == StressLevel.high) ...[
              const SizedBox(height: 12),
              const _CounselorCard(),
            ],
            const SizedBox(height: 16),
            SectionLabel(l10n.resultMayHelp),
            AppCard(
              key: const ValueKey('result-breathing'),
              onTap: () => context.push(AppPaths.breathing),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.air_rounded, color: AppColors.teal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.homeBreathing,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          l10n.homeBreathingSub,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMid,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.adaptive.arrow_forward_rounded,
                    color: AppColors.teal,
                  ),
                ],
              ),
            ),
            if (suggestions != null) ...[
              const SizedBox(height: 12),
              suggestions!,
            ],
            const SizedBox(height: 16),
            NotDiagnosisNote(text: l10n.notDiagnosis),
            const SizedBox(height: 20),
            PrimaryButton(
              key: const ValueKey('result-done'),
              label: l10n.resultDone,
              showArrow: false,
              onPressed: () => fromCheckin || !context.canPop()
                  ? context.go(AppPaths.home)
                  : context.pop(),
            ),
          ],
        ),
      ),
    );
  }

  static String _levelSentence(AppLocalizations l10n, StressLevel level) =>
      switch (level) {
        StressLevel.low => l10n.resultLowSentence,
        StressLevel.moderate => l10n.resultModerateSentence,
        StressLevel.high => l10n.resultHighSentence,
      };
}

/// What went into the score: questionnaire, diary, habits, each with the
/// weight the backend actually used ("Skipped" when left out).
class _PartsCard extends StatelessWidget {
  const _PartsCard({required this.result});

  final CombinedResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String pct(String k) => '${((result.weights[k] ?? 0) * 100).round()}%';
    Widget row(String key, IconData icon, String label, double? score) =>
        Padding(
          key: ValueKey('part-$key'),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.teal),
              const SizedBox(width: 10),
              Expanded(child: Text(label)),
              Text(
                score == null
                    ? l10n.habitsSkipped
                    : l10n.resultPartValue(StressGauge.format(score), pct(key)),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: score == null
                      ? AppColors.textGray
                      : AppColors.textDark,
                ),
              ),
            ],
          ),
        );
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(l10n.resultParts),
          row(
            'q',
            Icons.quiz_outlined,
            l10n.resultPartQuestions,
            result.qScore,
          ),
          row(
            'd',
            Icons.auto_stories_outlined,
            l10n.resultPartDiary,
            result.dScore,
          ),
          row(
            'h',
            Icons.bedtime_outlined,
            l10n.resultPartHabits,
            result.hScore,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.resultPartsNote,
            style: const TextStyle(fontSize: 12, color: AppColors.textMid),
          ),
        ],
      ),
    );
  }
}

class _CounselorCard extends StatelessWidget {
  const _CounselorCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      key: const ValueKey('result-counselor'),
      color: AppColors.redBg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.volunteer_activism_rounded,
                color: AppColors.redText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.resultCounselorTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.redText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(l10n.resultCounselorBody),
          const SizedBox(height: 12),
          PrimaryButton(
            key: const ValueKey('result-book'),
            label: l10n.homeCare,
            onPressed: () => context.push(AppPaths.book()),
          ),
        ],
      ),
    );
  }
}

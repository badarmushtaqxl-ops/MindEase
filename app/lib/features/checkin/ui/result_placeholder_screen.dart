import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../result_explain/result_explain.dart';
import '../state/checkin_controller.dart';
import 'widgets/level_badge.dart';

/// PLACEHOLDER until Umayya's result screen (M3 combined score + M5 SHAP)
/// replaces it: the questionnaire score Q and the level the backend gives it.
class ResultPlaceholderScreen extends ConsumerWidget {
  const ResultPlaceholderScreen({
    super.key,
    required this.assessmentId,
    required this.homePath,
  });

  final String assessmentId;
  final String homePath;

  static String formatScore(double q) =>
      q == q.roundToDouble() ? q.toInt().toString() : q.toStringAsFixed(1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final result = ref.watch(questionnaireResultProvider(assessmentId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkinResultTitle)),
      body: result.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () =>
              ref.invalidate(questionnaireResultProvider(assessmentId)),
        ),
        data: (r) => ListView(
          padding: AppTheme.pagePadding,
          children: [
            AppCard(
              child: Column(
                children: [
                  Text(
                    l10n.checkinResultScore,
                    style: text.titleMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatScore(r.qScore),
                    key: const ValueKey('q-score'),
                    style: text.displayMedium?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l10n.checkinResultOutOf,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Divider(height: 32),
                  Text(l10n.checkinResultLevel, style: text.titleMedium),
                  const SizedBox(height: 10),
                  LevelBadge(level: r.level),
                  const SizedBox(height: 16),
                  Text(
                    l10n.checkinResultOnlyQuestions,
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            if (AppConfig.devFakeLogin) ...[
              const SizedBox(height: 16),
              _DevPreview(assessmentId: assessmentId),
            ],
            const SizedBox(height: 16),
            NotDiagnosisNote(text: l10n.notDiagnosis),
            const SizedBox(height: 24),
            PrimaryButton(
              label: l10n.checkinFinish,
              showArrow: false,
              onPressed: () => context.go(homePath),
            ),
          ],
        ),
      ),
    );
  }
}

/// DEV ONLY until Umayya's result screen exists: the combined preview score
/// (questionnaire + diary) with the M5 "Why this result?" card under it.
class _DevPreview extends ConsumerWidget {
  const _DevPreview({required this.assessmentId});

  final String assessmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final preview = ref.watch(devResultPreviewProvider(assessmentId));
    return preview.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(devResultPreviewProvider(assessmentId)),
      ),
      data: (p) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            color: AppColors.adminBg,
            child: Column(
              children: [
                Text(l10n.explainPreviewTitle, style: text.titleMedium),
                const SizedBox(height: 4),
                Text(
                  ResultPlaceholderScreen.formatScore(p.finalScore),
                  style: text.displaySmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                LevelBadge(level: p.level),
                const SizedBox(height: 8),
                Text(
                  l10n.explainPreviewNote,
                  style: text.bodySmall?.copyWith(color: AppColors.adminFg),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          WhyThisResultCard(resultId: p.resultId),
        ],
      ),
    );
  }
}

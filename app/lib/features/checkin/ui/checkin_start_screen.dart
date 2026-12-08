import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_snack.dart';
import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../checkin_routes.dart';
import '../data/checkin_api.dart';
import '../data/checkin_models.dart';
import '../state/checkin_controller.dart';
import '../../../core/network/network_banner.dart';

/// "Today's check-in" card: Start / Continue, or "Done for today" with a
/// button to the result and "Take it again" (a new attempt with new questions;
/// the latest finished attempt counts for the day). Link to "My past check-ins".
class CheckinStartScreen extends ConsumerWidget {
  const CheckinStartScreen({super.key});

  Future<void> _openQuestions(BuildContext context, WidgetRef ref) async {
    // Fresh from the backend every time (creates or resumes today's check-in).
    ref.invalidate(checkinControllerProvider);
    await context.push(CheckinRoutes.questions);
    ref.invalidate(todayStatusProvider);
  }

  Future<void> _takeAgain(BuildContext context, WidgetRef ref) async {
    try {
      // Creates the new attempt (new set of 10); the questions screen then
      // resumes it like any unfinished check-in.
      await ref.read(checkinApiProvider).startAgain();
    } catch (e) {
      if (context.mounted) {
        showAppSnack(
          context,
          e is ApiException
              ? apiErrorText(AppLocalizations.of(context), e)
              : AppLocalizations.of(context).commonError,
          kind: SnackKind.error,
        );
      }
      return;
    }
    if (context.mounted) await _openQuestions(context, ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(todayStatusProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkinTitle)),
      body: status.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(todayStatusProvider),
        ),
        data: (today) => ListView(
          padding: AppTheme.pagePadding,
          children: [
            if (today.status == CheckinStatus.submitted)
              AppCard(
                selected: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 44,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.checkinDoneTitle,
                      style: text.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.checkinDoneBody,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.checkinAttemptsToday(today.submittedToday),
                      key: const ValueKey('checkin-attempts'),
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: l10n.checkinSeeResult,
                      onPressed: () => context.push(
                        AppPaths.result(
                          today.dayResultId ?? today.assessmentId!,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const ValueKey('checkin-again'),
                      onPressed: () => _takeAgain(context, ref),
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(l10n.checkinAgain),
                    ),
                  ],
                ),
              )
            else
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.quiz_outlined,
                      size: 40,
                      color: AppColors.primarySoft,
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.checkinTitle, style: text.titleLarge),
                    const SizedBox(height: 6),
                    Text(
                      l10n.checkinIntro,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (today.status == CheckinStatus.draft) ...[
                      const SizedBox(height: 16),
                      LinearProgressIndicator(
                        value: today.answered / today.total,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.checkinProgressSoFar(today.answered, today.total),
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: today.status == CheckinStatus.draft
                          ? l10n.checkinContinue
                          : l10n.checkinStart,
                      onPressed: () => _openQuestions(context, ref),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            TextButton.icon(
              key: const ValueKey('checkin-history'),
              onPressed: () => context.push(CheckinRoutes.history),
              icon: const Icon(Icons.history_rounded),
              label: Text(l10n.checkinHistory),
            ),
          ],
        ),
      ),
    );
  }
}

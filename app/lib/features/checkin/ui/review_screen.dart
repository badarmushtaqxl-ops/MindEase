import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/topic_labels.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../checkin_routes.dart';
import '../data/checkin_models.dart';
import '../state/checkin_controller.dart';
import '../state/question_display.dart';
import 'widgets/question_language_scope.dart';
import 'widgets/question_text.dart';

/// All 10 answers; tap one to change it; Submit when all are answered.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  bool _submitting = false;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(checkinControllerProvider.notifier)
          .submit();
      if (!mounted) return;
      ref.invalidate(todayStatusProvider);
      // Questions → diary (optional) → result (TWO-DAY-PLAN flow).
      context.go(AppPaths.diaryThen(CheckinRoutes.result(result.assessmentId)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ApiException
                ? e.message
                : l10n.checkinSubmitBlocked(
                    ref.read(checkinControllerProvider).value?.total ?? 10,
                  ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(checkinControllerProvider);
    final display = ref.watch(questionDisplayProvider);

    return session.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(error: e),
      ),
      data: (s) {
        final language = display.languageOr(s.checkin.language);
        return QuestionLanguageScope(
          language: language,
          child: Builder(builder: (context) => _page(context, s, language)),
        );
      },
    );
  }

  Widget _page(
    BuildContext context,
    CheckinSession s,
    QuestionLanguage language,
  ) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final labels = {
      for (final o in s.checkin.options) o.value: o.label.of(language),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkinReviewTitle)),
      body: ListView(
        padding: AppTheme.pagePadding,
        children: [
          Text(
            l10n.checkinReviewHint,
            style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          for (final (i, q) in s.checkin.questions.indexed) ...[
            AppCard(
              key: ValueKey('review-${q.id}'),
              padding: const EdgeInsets.all(16),
              onTap: () {
                ref.read(checkinControllerProvider.notifier).goTo(i);
                context.pop();
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}.',
                    style: text.titleMedium?.copyWith(color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LanguageText(
                          q.text.of(language),
                          language: language,
                          style: text.bodyMedium,
                        ),
                        const SizedBox(height: 6),
                        s.answers[q.id] == null
                            ? Text(
                                l10n.checkinNotAnswered,
                                style: text.titleSmall?.copyWith(
                                  color: AppColors.error,
                                ),
                              )
                            : LanguageText(
                                labels[s.answers[q.id]]!,
                                language: language,
                                style: text.titleSmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ],
                    ),
                  ),
                  const Icon(Icons.edit_outlined, color: AppColors.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          const _TodayDiaryCard(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!s.allAnswered) ...[
                Text(
                  l10n.checkinSubmitBlocked(s.total),
                  style: text.bodySmall?.copyWith(color: AppColors.error),
                ),
                const SizedBox(height: 8),
              ],
              PrimaryButton(
                key: const ValueKey('submit'),
                label: l10n.checkinSubmit,
                loading: _submitting || s.isSaving,
                onPressed: s.allAnswered ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's diary on the review screen (read through the diary API; the
/// diary itself is edited on its own screen).
class _TodayDiaryCard extends ConsumerWidget {
  const _TodayDiaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final diary = ref.watch(todayDiaryPreviewProvider);

    Future<void> openDiary() async {
      await context.push(AppPaths.diary);
      ref.invalidate(todayDiaryPreviewProvider);
    }

    return AppCard(
      key: const ValueKey('review-diary'),
      padding: const EdgeInsets.all(16),
      onTap: openDiary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.edit_note_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l10n.reviewDiaryTitle, style: text.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: 8),
          switch (diary) {
            AsyncData(value: final d?) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  d.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium,
                ),
                if (d.topics.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final t in d.topics)
                        Chip(
                          label: Text(topicLabel(l10n, t)),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
              ],
            ),
            AsyncData() => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.reviewDiaryEmpty,
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: openDiary,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.reviewDiaryWrite),
                  ),
                ),
              ],
            ),
            AsyncError() => Text(
              l10n.reviewDiaryEmpty,
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            _ => const LinearProgressIndicator(),
          },
        ],
      ),
    );
  }
}

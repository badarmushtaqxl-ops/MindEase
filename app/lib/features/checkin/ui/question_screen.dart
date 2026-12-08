import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_snack.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/state_views.dart';
import '../checkin_routes.dart';
import '../data/checkin_models.dart';
import '../state/checkin_controller.dart';
import '../state/question_display.dart';
import '../state/written_draft.dart';
import 'widgets/language_switch.dart';
import 'widgets/question_language_scope.dart';
import 'widgets/question_text.dart';
import 'widgets/written_answer_panel.dart';

/// One question per page: language switch, "3 / 10" progress, the question,
/// five answer buttons, Back / Next. Each tap is saved at once.
class QuestionScreen extends ConsumerWidget {
  const QuestionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(checkinControllerProvider);
    final display = ref.watch(questionDisplayProvider);

    ref.listen(
      checkinControllerProvider.select((s) => s.value?.saveFailures ?? 0),
      (before, now) {
        if (now > (before ?? 0)) {
          showAppSnack(
            context,
            AppLocalizations.of(context).checkinSaveFailed,
            kind: SnackKind.error,
          );
        }
      },
    );

    // No internet: the answer stays on screen and on the phone; say so once
    // per offline spell (the first kept answer).
    ref.listen(
      checkinControllerProvider.select((s) => s.value?.waiting.length ?? 0),
      (before, now) {
        if ((before ?? 0) == 0 && now > 0) {
          showAppSnack(
            context,
            AppLocalizations.of(context).netOfflineBody,
            kind: SnackKind.info,
          );
        }
      },
    );

    return session.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: LoadingView(message: AppLocalizations.of(context).commonLoading),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          error: e,
          onRetry: () => ref.invalidate(checkinControllerProvider),
        ),
      ),
      data: (s) {
        final language = display.languageOr(s.checkin.language);
        return QuestionLanguageScope(
          language: language,
          child: _QuestionPage(
            session: s,
            language: language,
            showAll: display.showAll,
          ),
        );
      },
    );
  }
}

class _QuestionPage extends ConsumerWidget {
  const _QuestionPage({
    required this.session,
    required this.language,
    required this.showAll,
  });

  final CheckinSession session;
  final QuestionLanguage language;
  final bool showAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(checkinControllerProvider.notifier);
    final text = Theme.of(context).textTheme;
    final q = session.current;
    final chosen = session.answers[q.id];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.checkinTitle),
        actions: [
          if (session.allAnswered)
            TextButton(
              onPressed: () => context.push(CheckinRoutes.review),
              child: Text(l10n.checkinReviewAction),
            ),
        ],
      ),
      body: ListView(
        padding: AppTheme.pagePadding,
        children: [
          LanguageSwitch(language: language),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                // The bar fills smoothly from one question to the next.
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: (session.index + 1) / session.total),
                  duration: Motion.of(context, Motion.slow),
                  curve: Motion.move,
                  builder: (_, v, _) => LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                l10n.checkinProgress(session.index + 1, session.total),
                key: const ValueKey('progress'),
                style: text.titleSmall?.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.checkinInstruction,
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          _QuestionSlide(
            index: session.index,
            child: AppCard(
              key: ValueKey('question-card-${q.id}'),
              child: QuestionText(
                texts: q.text,
                language: language,
                showAll: showAll,
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final o in session.checkin.options) ...[
            _AnswerButton(
              key: ValueKey('answer-${o.value}'),
              label: o.label.of(language),
              language: language,
              selected: chosen == o.value,
              onTap: () {
                // With own words written: the tap is the student's own choice
                // ("Change" / no suggestion) and is saved WITH the words.
                final draft = ref.read(writtenDraftsProvider.notifier).of(q.id);
                final words = draft.open && draft.hasText
                    ? draft.text.trim()
                    : null;
                controller.answer(q.id, o.value, language, writtenText: words);
                if (words != null) {
                  ref
                      .read(writtenDraftsProvider.notifier)
                      .update(
                        q.id,
                        (d) => d.copyWith(saved: true, changing: true),
                      );
                }
              },
            ),
            const SizedBox(height: 10),
          ],
          WrittenAnswerPanel(
            key: ValueKey('written-${q.id}'),
            assessmentId: session.checkin.assessmentId,
            question: q,
            options: session.checkin.options,
            language: language,
          ),
          SizedBox(
            height: 20,
            child: session.saving.contains(q.id)
                ? Text(
                    l10n.checkinSaving,
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  )
                : null,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: session.isFirst ? null : controller.back,
                  child: Text(l10n.checkinBack),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const ValueKey('next'),
                  onPressed: chosen == null
                      ? null
                      : session.isLast
                      ? () => context.push(CheckinRoutes.review)
                      : controller.next,
                  child: Text(
                    session.isLast
                        ? l10n.checkinReviewAction
                        : l10n.checkinNext,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The question card slides in from the side it comes from: from the right
/// on Next, from the left on Back (mirrored for Urdu).
class _QuestionSlide extends StatefulWidget {
  const _QuestionSlide({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_QuestionSlide> createState() => _QuestionSlideState();
}

class _QuestionSlideState extends State<_QuestionSlide> {
  late int _last = widget.index;
  double _from = 1;

  @override
  void didUpdateWidget(_QuestionSlide old) {
    super.didUpdateWidget(old);
    if (widget.index != _last) {
      _from = widget.index > _last ? 1 : -1;
      _last = widget.index;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dx = (rtl ? -_from : _from) * 0.12;
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.medium),
      switchInCurve: Motion.enter,
      switchOutCurve: Curves.easeIn,
      // Only the new card takes space; the old one fades out on top.
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, a) {
        final incoming = child.key == widget.child.key;
        return FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: Offset(incoming ? dx : -dx, 0),
              end: Offset.zero,
            ).animate(a),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    super.key,
    required this.label,
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final QuestionLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: selected ? AppColors.primaryDark : AppColors.text,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    );
    return Semantics(
      selected: selected,
      button: true,
      child: AppCard(
        selected: selected,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            AnimatedSwitcher(
              duration: Motion.of(context, Motion.fast),
              transitionBuilder: (child, a) =>
                  ScaleTransition(scale: a, child: child),
              child: Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                key: ValueKey(selected),
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: language == QuestionLanguage.ur
                  ? Text(
                      label,
                      style: AppTheme.urdu(style).copyWith(height: 1.6),
                    )
                  : Text(label, style: style),
            ),
          ],
        ),
      ),
    );
  }
}

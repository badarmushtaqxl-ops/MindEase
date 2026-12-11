import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_snack.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/help_sheet.dart';
import '../../data/checkin_api.dart';
import '../../data/checkin_models.dart';
import '../../state/checkin_controller.dart';
import '../../state/written_draft.dart';
import '../../../../core/network/network_banner.dart';

/// "Write instead" under the five options: the student types in their own
/// words, our text model SUGGESTS an option, the student taps Confirm or
/// Change. Only the confirmed option is saved and scored (CLAUDE.md rule 5).
/// The backend's safety check runs first; the help sheet comes before
/// anything else.
class WrittenAnswerPanel extends ConsumerStatefulWidget {
  const WrittenAnswerPanel({
    super.key,
    required this.assessmentId,
    required this.question,
    required this.options,
    required this.language,
  });

  final String assessmentId;
  final CheckinQuestion question;
  final List<AnswerOption> options;
  final QuestionLanguage language;

  @override
  ConsumerState<WrittenAnswerPanel> createState() => _WrittenAnswerPanelState();
}

class _WrittenAnswerPanelState extends ConsumerState<WrittenAnswerPanel> {
  late final TextEditingController _text;

  String get _qid => widget.question.id;
  WrittenDrafts get _drafts => ref.read(writtenDraftsProvider.notifier);

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: _drafts.of(_qid).text);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String _label(int option) => widget.options
      .firstWhere((o) => o.value == option)
      .label
      .of(widget.language);

  Future<void> _suggest() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _drafts.update(_qid, (d) => d.copyWith(loading: true));
    try {
      final s = await ref
          .read(checkinApiProvider)
          .suggest(widget.assessmentId, _qid, text);
      if (!mounted) return;
      _drafts.update(_qid, (d) => d.copyWith(loading: false));
      // Danger signals win: the help message comes before the suggestion.
      if (s.safetyFlag) {
        await showHelpSheet(
          context,
          locale: widget.language.locale,
          direction: widget.language.direction,
        );
        if (!mounted) return;
      }
      _drafts.update(
        _qid,
        (d) => s.option == null
            // Model unavailable → the student simply picks an option.
            ? d.copyWith(suggested: () => null, changing: true)
            : d.copyWith(suggested: () => s.option, changing: false),
      );
      if (s.tooShort) {
        showAppSnack(
          context,
          AppLocalizations.of(context).checkinTooShort,
          kind: SnackKind.info,
        );
      }
    } catch (e) {
      if (!mounted) return;
      _drafts.update(_qid, (d) => d.copyWith(loading: false));
      showAppSnack(
        context,
        e is ApiException
            ? apiErrorText(AppLocalizations.of(context), e)
            : AppLocalizations.of(context).commonError,
        kind: SnackKind.error,
      );
    }
  }

  Future<void> _confirm(int option) async {
    await ref
        .read(checkinControllerProvider.notifier)
        .answer(_qid, option, widget.language, writtenText: _text.text.trim());
    _drafts.update(_qid, (d) => d.copyWith(saved: true));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final d =
        ref.watch(writtenDraftsProvider.select((m) => m[_qid])) ??
        const WrittenDraft();
    final isUrdu = widget.language == QuestionLanguage.ur;

    if (!d.open) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const ValueKey('write-instead'),
          onPressed: () => _drafts.update(_qid, (d) => d.copyWith(open: true)),
          icon: const Icon(Icons.edit_note_rounded),
          label: Text(l10n.checkinWriteInstead),
        ),
      );
    }

    return AppCard(
      key: const ValueKey('written-panel'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Directionality(
            textDirection: widget.language.direction,
            child: TextField(
              key: const ValueKey('written-text'),
              controller: _text,
              minLines: 2,
              maxLines: 5,
              maxLength: 1000,
              style: isUrdu ? AppTheme.urdu(text.bodyLarge) : text.bodyLarge,
              decoration: InputDecoration(hintText: l10n.checkinWriteHint),
              onChanged: (v) => _drafts.setText(_qid, v),
            ),
          ),
          if (d.suggested == null && !d.changing)
            FilledButton(
              key: const ValueKey('get-suggestion'),
              onPressed: d.hasText && !d.loading ? _suggest : null,
              child: d.loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(l10n.checkinGetSuggestion),
            ),
          if (d.suggested != null && !d.changing) ...[
            Text(
              l10n.checkinSuggested(_label(d.suggested!)),
              key: const ValueKey('suggested-text'),
              style:
                  (isUrdu ? AppTheme.urdu(text.titleMedium) : text.titleMedium)
                      ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              l10n.checkinSuggestionNote,
              style: text.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('suggest-confirm'),
                    onPressed: () => _confirm(d.suggested!),
                    child: Text(l10n.checkinConfirm),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('suggest-change'),
                    onPressed: () =>
                        _drafts.update(_qid, (d) => d.copyWith(changing: true)),
                    child: Text(l10n.checkinChange),
                  ),
                ),
              ],
            ),
          ],
          if (d.changing && !d.saved)
            Text(
              l10n.checkinPickOption,
              key: const ValueKey('pick-option'),
              style: text.bodyMedium?.copyWith(color: AppColors.primary),
            ),
          if (d.saved)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.checkinWrittenSaved,
                key: const ValueKey('written-saved'),
                style: text.bodySmall?.copyWith(color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }
}

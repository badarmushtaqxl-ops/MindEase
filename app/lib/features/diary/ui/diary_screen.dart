import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_snack.dart';
import '../../../core/api/api_client.dart';
import '../../../core/drafts/draft_store.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/topic_labels.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/help_sheet.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../data/diary_api.dart';
import '../data/diary_models.dart';
import 'voice_note_bar.dart';
import '../../../core/network/network_banner.dart';

/// M2 typed diary: text box, language chip, Save. If the backend's safety
/// check fires, the help message is shown FIRST, before topics or anything else.
/// What the student types is kept on the phone (draft) until it is saved, so
/// no internet or a closed app never loses it.
class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key, this.next, required this.homePath});

  /// Where Continue / Skip goes (e.g. the result). null → back to the caller.
  final String? next;
  final String homePath;

  /// One diary per day: one draft per day.
  static String draftKey(DateTime day) =>
      'diary.${day.year}-${day.month}-${day.day}';

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  final _text = TextEditingController();
  DiaryLanguage _language = DiaryLanguage.en;
  DiaryEntry? _saved;
  bool _loadedOnce = false;
  bool _saving = false;

  /// 'voice' once a voice note filled the text (the student may still edit it).
  String _source = 'text';

  Timer? _keepTimer;

  late final DraftStore _drafts = ref.read(draftStoreProvider);
  late final String _key = DiaryScreen.draftKey(DateTime.now());

  @override
  void dispose() {
    _keepTimer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _fillFrom(DiaryEntry? entry) {
    if (_loadedOnce) return;
    _loadedOnce = true;
    if (entry != null) {
      _saved = entry;
      _text.text = entry.text;
      _language = entry.language;
    }
    unawaited(_restoreDraft(entry));
  }

  /// Words typed earlier but not saved (no internet, app closed) come back.
  Future<void> _restoreDraft(DiaryEntry? entry) async {
    try {
      final raw = await _drafts.read(_key);
      if (raw == null || !mounted) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final text = j['text'] as String? ?? '';
      if (text.trim().isEmpty || text == entry?.text) return;
      setState(() {
        _text.text = text;
        _language = DiaryLanguage.fromApi(j['lang'] as String?);
        _source = j['source'] == 'voice' ? 'voice' : 'text';
      });
      showAppSnack(context, AppLocalizations.of(context).netDraftRestored);
    } catch (_) {
      // A broken draft is simply forgotten.
    }
  }

  void _keepSoon() {
    _keepTimer?.cancel();
    _keepTimer = Timer(const Duration(milliseconds: 600), () {
      final text = _text.text;
      unawaited(
        text.trim().isEmpty || text == _saved?.text
            ? _drafts.remove(_key)
            : _drafts.write(
                _key,
                jsonEncode({
                  'text': text,
                  'lang': _language.apiCode,
                  'source': _source,
                }),
              ),
      );
    });
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    setState(() => _saving = true);
    final api = ref.read(diaryApiProvider);
    try {
      final entry = _saved == null
          ? await api.create(text, _language, source: _source)
          : await api.update(_saved!.id, text, _language, source: _source);
      _keepTimer?.cancel();
      await _drafts.remove(_key);
      if (!mounted) return;
      setState(() => _saving = false);
      // Danger signals win: the help message comes before anything else
      // (topics and "saved" appear only after it is closed).
      if (entry.safetyFlag) {
        await showHelpSheet(
          context,
          locale: entry.language.locale,
          direction: entry.language.direction,
        );
      }
      if (!mounted) return;
      setState(() => _saved = entry);
      showAppSnack(
        context,
        AppLocalizations.of(context).diarySaved,
        kind: SnackKind.success,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(
        context,
        e is ApiException
            ? apiErrorText(AppLocalizations.of(context), e)
            : AppLocalizations.of(context).commonError,
        kind: SnackKind.error,
      );
    }
  }

  void _leave() {
    final next = widget.next;
    if (next != null && next.startsWith('/')) {
      context.go(next);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.homePath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayDiaryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.diaryTitle)),
      body: today.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(todayDiaryProvider),
        ),
        data: (entry) {
          _fillFrom(entry);
          return _form(context, l10n);
        },
      ),
      bottomNavigationBar: today.hasValue
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: _saved == null
                    ? TextButton(
                        key: const ValueKey('diary-skip'),
                        onPressed: _leave,
                        child: Text(l10n.diarySkip),
                      )
                    : PrimaryButton(
                        key: const ValueKey('diary-continue'),
                        label: l10n.diaryContinue,
                        onPressed: _leave,
                      ),
              ),
            )
          : null,
    );
  }

  Widget _form(BuildContext context, AppLocalizations l10n) {
    final text = Theme.of(context).textTheme;
    final isUrdu = _language == DiaryLanguage.ur;
    final fieldStyle = isUrdu ? AppTheme.urdu(text.bodyLarge) : text.bodyLarge;

    return ListView(
      // Extra room at the bottom: every button can be scrolled clear of
      // anything floating over the page (phone overlays, debug tools).
      padding: AppTheme.pagePadding.copyWith(bottom: 96),
      children: [
        Text(
          l10n.diaryIntro,
          style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(l10n.diaryLanguage, style: text.labelLarge),
            const SizedBox(width: 12),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final (lang, label) in [
                      (DiaryLanguage.en, l10n.checkinLangEn),
                      (DiaryLanguage.ur, l10n.checkinLangUr),
                      (DiaryLanguage.urLatn, l10n.checkinLangRoman),
                    ])
                      ChoiceChip(
                        key: ValueKey('diary-lang-${lang.apiCode}'),
                        label: Text(
                          label,
                          style: lang == DiaryLanguage.ur
                              ? AppTheme.urdu(null).copyWith(height: 1.2)
                              : null,
                        ),
                        selected: _language == lang,
                        onSelected: (_) {
                          setState(() => _language = lang);
                          _keepSoon();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Directionality(
          textDirection: _language.direction,
          child: TextField(
            key: const ValueKey('diary-text'),
            controller: _text,
            minLines: 6,
            maxLines: 12,
            maxLength: 5000,
            style: fieldStyle,
            textAlign: TextAlign.start,
            decoration: InputDecoration(hintText: l10n.diaryHint),
            onChanged: (_) {
              setState(() {});
              _keepSoon();
            },
          ),
        ),
        VoiceNoteBar(
          language: _language,
          onTranscript: (spoken) => setState(() {
            final before = _text.text.trim();
            _text.text = before.isEmpty ? spoken : '$before $spoken';
            _source = 'voice';
            _keepSoon();
          }),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          key: const ValueKey('diary-save'),
          label: _saved == null ? l10n.diarySave : l10n.diaryUpdate,
          showArrow: false,
          loading: _saving,
          onPressed: _text.text.trim().isEmpty ? null : _save,
        ),
        if (_saved?.tooShort ?? false) ...[
          const SizedBox(height: 20),
          AppCard(
            key: const ValueKey('diary-too-short'),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(l10n.diaryTooShort, style: text.bodyMedium),
                ),
              ],
            ),
          ),
        ],
        if (_saved != null) ...[
          const SizedBox(height: 20),
          AppCard(
            key: const ValueKey('diary-topics'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.diaryTopics, style: text.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in shownTopics(_saved!.topics))
                      Chip(label: Text(topicLabel(l10n, t))),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.diaryPrivate,
                style: text.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        NotDiagnosisNote(text: l10n.notDiagnosis),
      ],
    );
  }
}

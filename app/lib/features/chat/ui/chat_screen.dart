import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_snack.dart';
import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/help_sheet.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/voice/speaker.dart';
import '../chat_routes.dart';
import '../data/chat_api.dart';
import '../data/chat_models.dart';
import 'chat_list_screen.dart';
import 'chat_mic_button.dart';
import 'typing_dots.dart';

/// M7 AI chatbot (MASTER-PLAN §15 M7). Bubbles, typing indicator, the consent
/// switch at the top, "AI-generated" on every reply, and "Talk to a counselor".
/// The backend replies in the language and script the student wrote in (the
/// app's language is only the fallback). "My chats" opens old chats to
/// continue them; the mic turns speech into editable text (Whisper); the
/// speaker reads a reply aloud with the phone's text-to-speech. If the
/// backend's safety check fires, the help message is shown BEFORE anything else.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  ChatSession? _chat;
  bool _waiting = false;
  bool _suggestCounselor = false;

  /// The text in the box came from the mic (sent with source=voice).
  bool _fromVoice = false;

  /// The reply being read aloud (its speaker shows "stop").
  String? _speakingId;
  late final Speaker _speaker = ref.read(speakerProvider);

  @override
  void dispose() {
    if (_speakingId != null) _speaker.stop();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _language {
    final l = Localizations.localeOf(context);
    return chatLanguageCode(l.languageCode, l.scriptCode);
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  void _snack(String text) =>
      showAppSnack(context, text, kind: SnackKind.error);

  String _errorText(Object e, AppLocalizations l10n) => switch (e) {
    ApiException(code: 'ai_busy') => l10n.chatBusy,
    ApiException(code: 'chat_limit') => l10n.chatLimit,
    ApiException(:final message) => message,
    _ => l10n.chatBusy,
  };

  Future<void> _send() async {
    final chat = _chat;
    final text = _input.text.trim();
    if (chat == null || text.isEmpty || _waiting) return;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final direction = Directionality.of(context);
    setState(() => _waiting = true);
    _input.clear();
    _toBottom();
    try {
      final r = await ref
          .read(chatApiProvider)
          .send(
            chat.id,
            text,
            _language,
            source: _fromVoice ? 'voice' : 'text',
          );
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _fromVoice = false;
      });
      // Danger signals win: the help message comes before the bubbles.
      if (r.showHelp) {
        await showHelpSheet(context, locale: locale, direction: direction);
        if (!mounted) return;
      }
      setState(() {
        _chat = chat.copyWith(
          messages: [...?_chat?.messages, r.message, ?r.reply],
        );
        _suggestCounselor = _suggestCounselor || r.suggestCounselor;
      });
      _toBottom();
    } catch (e) {
      if (!mounted) return;
      // Keep the student's text (rule 7): put it back in the box.
      setState(() => _waiting = false);
      if (_input.text.isEmpty) _input.text = text;
      _snack(_errorText(e, l10n));
    }
  }

  Future<void> _setUseResult(bool value) async {
    final chat = _chat;
    if (chat == null) return;
    setState(() => _chat = chat.copyWith(useResult: value));
    try {
      await ref.read(chatApiProvider).setUseResult(chat.id, value);
    } catch (e) {
      if (!mounted) return;
      setState(() => _chat = chat);
      _snack(_errorText(e, AppLocalizations.of(context)));
    }
  }

  Future<void> _newChat() async {
    try {
      final chat = await ref.read(chatApiProvider).create();
      if (!mounted) return;
      setState(() {
        _chat = chat;
        _suggestCounselor = false;
      });
    } catch (e) {
      if (mounted) _snack(_errorText(e, AppLocalizations.of(context)));
    }
  }

  void _counselor() => context.push(AppPaths.counselors);

  void _onTranscript(String words) {
    final now = _input.text.trim();
    _input.text = now.isEmpty ? words : '$now $words';
    _input.selection = TextSelection.collapsed(offset: _input.text.length);
    setState(() => _fromVoice = true);
  }

  Future<void> _listen(ChatMessage m) async {
    if (_speakingId == m.id) {
      await _speaker.stop();
      if (mounted) setState(() => _speakingId = null);
      return;
    }
    setState(() => _speakingId = m.id);
    final result = await _speaker.speak(m.content);
    if (!mounted) return;
    if (result == SpeakResult.noVoice) {
      setState(() => _speakingId = null);
      _snack(AppLocalizations.of(context).chatNoVoice);
    }
  }

  /// "My chats": open an old chat to continue it, start a new one, or come
  /// back after deleting (a deleted open chat is replaced by the latest one).
  Future<void> _openList() async {
    final r = await context.push<ChatListResult>(ChatRoutes.list);
    if (!mounted || r == null) return;
    if (r.newChat) return _newChat();
    final open = r.openId;
    if (open != null && open != _chat?.id) {
      try {
        final chat = await ref.read(chatApiProvider).open(open);
        if (!mounted) return;
        setState(() {
          _chat = chat;
          _suggestCounselor = false;
        });
        _toBottom();
      } catch (e) {
        if (mounted) _snack(_errorText(e, AppLocalizations.of(context)));
      }
      return;
    }
    if (r.deleted.contains(_chat?.id)) {
      setState(() => _chat = null);
      ref.invalidate(currentChatProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loaded = ref.watch(currentChatProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatTitle),
        actions: [
          IconButton(
            key: const ValueKey('chat-counselor'),
            tooltip: l10n.chatTalkCounselor,
            icon: const Icon(Icons.support_agent_rounded),
            onPressed: _counselor,
          ),
          IconButton(
            key: const ValueKey('chat-my-chats'),
            tooltip: l10n.chatMyChats,
            icon: const Icon(Icons.forum_outlined),
            onPressed: _waiting ? null : _openList,
          ),
          IconButton(
            key: const ValueKey('chat-new'),
            tooltip: l10n.chatNew,
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: _waiting ? null : _newChat,
          ),
        ],
      ),
      body: loaded.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(currentChatProvider),
        ),
        data: (chat) {
          _chat ??= chat;
          return _body(context, l10n, _chat!);
        },
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n, ChatSession chat) {
    final text = Theme.of(context).textTheme;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return SafeArea(
      child: Column(
        children: [
          Material(
            color: AppColors.mint,
            child: SwitchListTile(
              key: const ValueKey('chat-use-result'),
              dense: true,
              visualDensity: VisualDensity.compact,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              value: chat.useResult,
              onChanged: _setUseResult,
              title: Text(l10n.chatUseResult, style: text.titleSmall),
              // While typing (keyboard open) the help line steps aside so
              // the messages keep room on a small phone.
              subtitle: keyboardOpen
                  ? null
                  : Text(
                      l10n.chatUseResultHelp,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
            ),
          ),
          Expanded(
            child: ListView(
              key: const ValueKey('chat-list'),
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              children: [
                _Bubble(
                  text: l10n.chatEmpty,
                  fromStudent: false,
                  aiLabel: null,
                ),
                for (final m in chat.messages)
                  _Bubble(
                    key: ValueKey('msg-${m.id}'),
                    text: m.content,
                    fromStudent: m.fromStudent,
                    aiLabel: m.aiGenerated ? l10n.chatAiLabel : null,
                    listen: m.fromStudent
                        ? null
                        : _ListenButton(
                            key: ValueKey('chat-listen-${m.id}'),
                            speaking: _speakingId == m.id,
                            onPressed: () => _listen(m),
                          ),
                  ),
                // Shown inside the chat (it scrolls), so the box stays big
                // enough to type in on a small phone with the keyboard open.
                if (_suggestCounselor)
                  _CounselorTip(
                    key: const ValueKey('chat-suggest-counselor'),
                    text: l10n.chatSuggestCounselor,
                    button: l10n.chatTalkCounselor,
                    onPressed: _counselor,
                  ),
                if (_waiting)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: TypingDots(
                        key: const ValueKey('chat-typing'),
                        semanticsLabel: l10n.chatTyping,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ChatMicButton(
                  language: _language,
                  enabled: !_waiting,
                  onTranscript: _onTranscript,
                ),
                Expanded(
                  child: TextField(
                    key: const ValueKey('chat-input'),
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: l10n.chatHint,
                      counterText: '',
                      helperText: _fromVoice ? l10n.chatVoiceCheck : null,
                      helperMaxLines: 2,
                    ),
                    onChanged: (_) => setState(() {
                      if (_input.text.trim().isEmpty) _fromVoice = false;
                    }),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  key: const ValueKey('chat-send'),
                  tooltip: l10n.chatSend,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: _waiting || _input.text.trim().isEmpty
                      ? null
                      : _send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: NotDiagnosisNote(text: l10n.notDiagnosis),
          ),
        ],
      ),
    );
  }
}

final _urduLetter = RegExp(r'[\u0600-\u06FF]');

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.text,
    required this.fromStudent,
    required this.aiLabel,
    this.listen,
  });

  final String text;
  final bool fromStudent;

  /// Speaker button under a chatbot reply (null for the student's messages).
  final Widget? listen;

  /// "AI-generated" under every chatbot reply (rule 7); null for the student.
  final String? aiLabel;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    const radius = Radius.circular(18);
    return Align(
      alignment: fromStudent
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: fromStudent ? AppColors.primary : AppColors.surface,
            border: fromStudent ? null : Border.all(color: AppColors.border),
            borderRadius: BorderRadiusDirectional.only(
              topStart: radius,
              topEnd: radius,
              bottomStart: fromStudent ? radius : const Radius.circular(4),
              bottomEnd: fromStudent ? const Radius.circular(4) : radius,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                // Roman Urdu / English stay left-to-right even in the Urdu
                // app, and Urdu stays right-to-left in the English app.
                textDirection: _urduLetter.hasMatch(text)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: style.bodyLarge?.copyWith(
                  color: fromStudent ? Colors.white : AppColors.text,
                ),
              ),
              if (aiLabel != null || listen != null) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (aiLabel != null)
                      Flexible(
                        child: Text(
                          aiLabel!,
                          style: style.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ?listen,
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ListenButton extends StatelessWidget {
  const _ListenButton({
    super.key,
    required this.speaking,
    required this.onPressed,
  });

  final bool speaking;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: speaking ? l10n.chatStopListening : l10n.chatListen,
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      color: AppColors.primary,
      onPressed: onPressed,
      icon: Icon(
        speaking ? Icons.stop_circle_outlined : Icons.volume_up_rounded,
      ),
    );
  }
}

class _CounselorTip extends StatelessWidget {
  const _CounselorTip({
    super.key,
    required this.text,
    required this.button,
    required this.onPressed,
  });

  final String text;
  final String button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(AppTheme.radiusField),
        border: Border.all(color: AppColors.mintBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: Theme.of(context).textTheme.bodyMedium),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.support_agent_rounded),
              label: Text(button),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/help_sheet.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/state_views.dart';
import '../data/chat_api.dart';
import '../data/chat_models.dart';
import 'typing_dots.dart';

/// M7 AI chatbot (MASTER-PLAN §15 M7). Bubbles, typing indicator, the consent
/// switch at the top, "AI-generated" on every reply, and "Talk to a counselor".
/// The reply language follows the app's language. If the backend's safety
/// check fires, the help message is shown BEFORE anything else.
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

  @override
  void dispose() {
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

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
      final r = await ref.read(chatApiProvider).send(chat.id, text, _language);
      if (!mounted) return;
      setState(() => _waiting = false);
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loaded = ref.watch(currentChatProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatTitle),
        actions: [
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
    return SafeArea(
      child: Column(
        children: [
          Material(
            color: AppColors.mint,
            child: SwitchListTile(
              key: const ValueKey('chat-use-result'),
              value: chat.useResult,
              onChanged: _setUseResult,
              title: Text(l10n.chatUseResult, style: text.titleSmall),
              subtitle: Text(
                l10n.chatUseResultHelp,
                style: text.bodySmall?.copyWith(color: AppColors.textMuted),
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
          if (_suggestCounselor)
            Container(
              key: const ValueKey('chat-suggest-counselor'),
              width: double.infinity,
              color: AppColors.mint,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(l10n.chatSuggestCounselor, style: text.bodyMedium),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('chat-counselor'),
                onPressed: _counselor,
                icon: const Icon(Icons.support_agent_rounded),
                label: Text(l10n.chatTalkCounselor),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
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
                    ),
                    onChanged: (_) => setState(() {}),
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
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: NotDiagnosisNote(text: l10n.notDiagnosis),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.text,
    required this.fromStudent,
    required this.aiLabel,
  });

  final String text;
  final bool fromStudent;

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
                style: style.bodyLarge?.copyWith(
                  color: fromStudent ? Colors.white : AppColors.text,
                ),
              ),
              if (aiLabel != null) ...[
                const SizedBox(height: 4),
                Text(
                  aiLabel!,
                  style: style.labelSmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/chat_api.dart';
import '../data/chat_models.dart';

/// What "My chats" hands back to the chat screen when it closes.
class ChatListResult {
  const ChatListResult({
    this.openId,
    this.newChat = false,
    this.deleted = const {},
  });

  /// Open this chat and continue it.
  final String? openId;

  /// Start a new chat.
  final bool newChat;

  /// Chats deleted here (the open chat may be one of them).
  final Set<String> deleted;
}

/// "My chats" (M7): every chat, newest first. Tap to open and continue,
/// delete with a confirmation, or start a new one. Only the student's own
/// chats exist here (backend + RLS).
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  final _deleted = <String>{};

  void _close([ChatListResult? r]) =>
      context.pop(r ?? ChatListResult(deleted: {..._deleted}));

  Future<void> _delete(ChatSession chat) async {
    final l10n = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.chatDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.chatCancel),
          ),
          TextButton(
            key: const ValueKey('chat-delete-yes'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.chatDeleteYes),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await ref.read(chatApiProvider).delete(chat.id);
      _deleted.add(chat.id);
      ref.invalidate(chatListProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : l10n.chatBusy)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(chatListProvider);
    final locale = Localizations.localeOf(context).languageCode;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.chatMyChats),
          leading: BackButton(onPressed: _close),
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const ValueKey('chat-list-new'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          onPressed: () =>
              _close(ChatListResult(newChat: true, deleted: {..._deleted})),
          icon: const Icon(Icons.add_comment_outlined),
          label: Text(l10n.chatNew),
        ),
        body: list.when(
          loading: () => LoadingView(message: l10n.commonLoading),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(chatListProvider),
          ),
          data: (chats) => chats.isEmpty
              ? Center(
                  child: Text(
                    l10n.chatNoChats,
                    key: const ValueKey('chat-list-empty'),
                  ),
                )
              : ListView.separated(
                  key: const ValueKey('chat-list-items'),
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
                  itemCount: chats.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final c = chats[i];
                    return ListTile(
                      key: ValueKey('chat-item-${c.id}'),
                      leading: const Icon(Icons.chat_bubble_outline_rounded),
                      title: Text(
                        c.title.isEmpty ? l10n.chatUntitled : c.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: c.updatedAt == null
                          ? null
                          : Text(
                              DateFormat.yMMMd(locale)
                                  .add_jm()
                                  .format(c.updatedAt!),
                            ),
                      onTap: () => _close(
                        ChatListResult(openId: c.id, deleted: {..._deleted}),
                      ),
                      trailing: IconButton(
                        key: ValueKey('chat-delete-${c.id}'),
                        tooltip: l10n.chatDelete,
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => _delete(c),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

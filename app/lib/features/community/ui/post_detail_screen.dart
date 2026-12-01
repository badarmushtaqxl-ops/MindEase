import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../community_paths.dart';
import '../data/community_api.dart';
import '../data/community_models.dart';
import 'community_widgets.dart';

/// One post with its replies. My own post: Edit / Delete. Others: Report.
/// Replies by verified counselors carry the Counselor label.
class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({super.key, required this.postId});

  final String postId;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

enum _Action { edit, delete, report }

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _reply = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  CommunityApi get _api => ref.read(communityApiProvider);

  void _reload() => ref.invalidate(postDetailProvider(widget.postId));

  Future<void> _sendReply() async {
    final words = _reply.text.trim();
    if (words.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _sending = true);
    try {
      final r = await _api.reply(widget.postId, words);
      if (!mounted) return;
      _reply.clear();
      if (r.showHelp) {
        await showCommunityHelp(context);
        if (mounted) showSnack(context, l10n.communityNotPublished);
      }
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errorText(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _report({String? postId, String? replyId}) async {
    final reason = await showReportDialog(context);
    if (reason == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    try {
      if (postId != null) {
        await _api.reportPost(postId, reason);
      } else {
        await _api.reportReply(replyId!, reason);
      }
      if (!mounted) return;
      showSnack(context, l10n.communityReportSent);
      // A reported post is hidden at once: leave it.
      if (postId != null) {
        context.pop();
      } else {
        _reload();
      }
    } catch (e) {
      if (mounted) showSnack(context, errorText(e));
    }
  }

  Future<void> _onAction(_Action a, Post post) async {
    final l10n = AppLocalizations.of(context);
    switch (a) {
      case _Action.edit:
        final saved = await context.push<bool>(
          CommunityPaths.edit(post.id),
          extra: post.text,
        );
        if (saved == true) _reload();
      case _Action.delete:
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.communityDeleteConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.communityCancel),
              ),
              TextButton(
                key: const ValueKey('confirm-delete'),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l10n.communityDelete),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        try {
          await _api.delete(post.id);
          if (mounted) context.pop();
        } catch (e) {
          if (mounted) showSnack(context, errorText(e));
        }
      case _Action.report:
        await _report(postId: post.id);
    }
  }

  Widget _postMenu(Post post, AppLocalizations l10n) =>
      PopupMenuButton<_Action>(
        key: const ValueKey('post-menu'),
        onSelected: (a) => _onAction(a, post),
        itemBuilder: (_) => [
          if (post.mine && post.status == PostStatus.published)
            PopupMenuItem(value: _Action.edit, child: Text(l10n.communityEdit)),
          if (post.mine)
            PopupMenuItem(
              key: const ValueKey('menu-delete'),
              value: _Action.delete,
              child: Text(l10n.communityDelete),
            ),
          if (!post.mine)
            PopupMenuItem(
              key: const ValueKey('menu-report'),
              value: _Action.report,
              child: Text(l10n.communityReport),
            ),
        ],
      );

  Widget _replyTile(Reply r, AppLocalizations l10n) {
    final text = Theme.of(context).textTheme;
    return Container(
      key: ValueKey('reply-${r.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthorLine(
            alias: r.alias,
            isCounselor: r.isCounselor,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatusChip(r.status),
                if (r.mine)
                  IconButton(
                    tooltip: l10n.communityDelete,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () async {
                      try {
                        await _api.deleteReply(r.id);
                        _reload();
                      } catch (e) {
                        if (mounted) showSnack(context, errorText(e));
                      }
                    },
                  )
                else
                  IconButton(
                    key: ValueKey('report-reply-${r.id}'),
                    tooltip: l10n.communityReport,
                    icon: const Icon(Icons.flag_outlined, size: 20),
                    onPressed: () => _report(replyId: r.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: Text(r.text, style: text.bodyMedium),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(postDetailProvider(widget.postId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.communityTitle)),
      body: detail.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) => ErrorView(error: e, onRetry: _reload),
        data: (d) => SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    PostCard(post: d.post, menu: _postMenu(d.post, l10n)),
                    Text(
                      l10n.communityReplies,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    for (final r in d.replies) _replyTile(r, l10n),
                  ],
                ),
              ),
              if (d.post.status == PostStatus.published)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('reply-text'),
                          controller: _reply,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: 1000,
                          decoration: InputDecoration(
                            hintText: l10n.communityReplyHint,
                            counterText: '',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      IconButton.filled(
                        key: const ValueKey('reply-send'),
                        tooltip: l10n.communityReplySend,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        onPressed: _sending || _reply.text.trim().isEmpty
                            ? null
                            : _sendReply,
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

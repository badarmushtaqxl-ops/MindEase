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

/// M11 feed: published posts, newest first. Reported posts are gone from here
/// at once (the backend hides them).
class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final feed = ref.watch(feedProvider);

    Future<void> compose() async {
      final posted = await context.push<bool>(CommunityPaths.newPost);
      if (posted == true) ref.invalidate(feedProvider);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.communityTitle),
        actions: [
          TextButton.icon(
            key: const ValueKey('community-mine'),
            onPressed: () async {
              await context.push(CommunityPaths.mine);
              ref.invalidate(feedProvider);
            },
            icon: const Icon(Icons.person_outline),
            label: Text(l10n.communityMyPosts),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('community-new'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: compose,
        icon: const Icon(Icons.edit_outlined),
        label: Text(l10n.communityNewPost),
      ),
      body: feed.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) =>
            ErrorView(error: e, onRetry: () => ref.invalidate(feedProvider)),
        data: (posts) => RefreshIndicator(
          onRefresh: () => ref.refresh(feedProvider.future),
          child: posts.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l10n.communityEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    for (final p in posts)
                      PostCard(
                        key: ValueKey('post-${p.id}'),
                        post: p,
                        maxLines: 6,
                        onTap: () => openPost(context, ref, p),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

Future<void> openPost(BuildContext context, WidgetRef ref, Post p) async {
  await context.push(CommunityPaths.post(p.id));
  ref
    ..invalidate(feedProvider)
    ..invalidate(myPostsProvider);
}

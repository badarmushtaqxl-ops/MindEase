import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/state_views.dart';
import '../data/community_api.dart';
import 'community_widgets.dart';
import 'feed_screen.dart';

/// My posts in every status: published, not published (held by the safety
/// check), under review (reported) or removed.
class MyPostsScreen extends ConsumerWidget {
  const MyPostsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine = ref.watch(myPostsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.communityMyPosts)),
      body: mine.when(
        loading: () => LoadingView(message: l10n.commonLoading),
        error: (e, _) =>
            ErrorView(error: e, onRetry: () => ref.invalidate(myPostsProvider)),
        data: (posts) => posts.isEmpty
            ? Center(child: Text(l10n.communityMyEmpty))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final p in posts)
                    PostCard(
                      key: ValueKey('mine-${p.id}'),
                      post: p,
                      maxLines: 4,
                      onTap: () => openPost(context, ref, p),
                    ),
                ],
              ),
      ),
    );
  }
}

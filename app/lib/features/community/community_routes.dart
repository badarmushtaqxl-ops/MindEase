import 'package:go_router/go_router.dart';

import 'community_paths.dart';
import 'ui/compose_screen.dart';
import 'ui/feed_screen.dart';
import 'ui/my_posts_screen.dart';
import 'ui/post_detail_screen.dart';

/// M11 — Community (Rehan). The host adds `communityRoutes()` to its GoRouter;
/// other features open it with AppPaths.community.
List<RouteBase> communityRoutes() => [
  GoRoute(path: CommunityPaths.feed, builder: (_, _) => const FeedScreen()),
  GoRoute(
    path: CommunityPaths.newPost,
    builder: (_, _) => const ComposeScreen(),
  ),
  GoRoute(path: CommunityPaths.mine, builder: (_, _) => const MyPostsScreen()),
  GoRoute(
    path: '${CommunityPaths.feed}/post/:id',
    builder: (_, s) => PostDetailScreen(postId: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '${CommunityPaths.feed}/post/:id/edit',
    builder: (_, s) => ComposeScreen(
      postId: s.pathParameters['id'],
      initialText: s.extra as String?,
    ),
  ),
];

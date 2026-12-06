import 'package:go_router/go_router.dart';

import '../../core/routing/app_paths.dart';
import 'ui/breathing_screen.dart';
import 'ui/content_detail_screen.dart';

/// Full-screen pages of M6. The Library TAB itself is [LibraryTab].
List<RouteBase> contentRoutes() => [
  GoRoute(
    path: '/content/:id',
    builder: (_, state) => ContentDetailScreen(id: state.pathParameters['id']!),
  ),
  GoRoute(path: AppPaths.breathing, builder: (_, _) => const BreathingScreen()),
];

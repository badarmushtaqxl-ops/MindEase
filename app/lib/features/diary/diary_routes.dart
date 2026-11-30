import 'package:go_router/go_router.dart';

import '../../core/routing/app_paths.dart';
import 'ui/diary_screen.dart';

/// M2 — the typed diary (Rehan). The host adds `diaryRoutes(homePath: …)`
/// to its GoRouter. Other features open it with [AppPaths.diary] /
/// [AppPaths.diaryThen] from lib/core.
List<RouteBase> diaryRoutes({required String homePath}) => [
  GoRoute(
    path: AppPaths.diary,
    builder: (_, state) => DiaryScreen(
      next: state.uri.queryParameters['next'],
      homePath: homePath,
    ),
  ),
];

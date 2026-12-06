import 'package:go_router/go_router.dart';

import '../../core/routing/app_paths.dart';
import 'ui/habit_entry_screen.dart';

/// The habit form (outside the tabs, full screen). The Habits TAB itself is
/// [HabitsTab], placed by the home shell.
List<RouteBase> habitsRoutes() => [
  GoRoute(
    path: AppPaths.habitsLog,
    builder: (_, state) =>
        HabitEntryScreen(next: state.uri.queryParameters['next']),
  ),
];

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'counselor_paths.dart';
import 'ui/counselor_shell.dart';
import 'ui/home_tab.dart';
import 'ui/notes_tab.dart';
import 'ui/profile_tab.dart';
import 'ui/sessions_tab.dart';
import 'ui/student_levels_screen.dart';
import 'ui/students_tab.dart';

/// The counselor portal: five tabs (each keeps its own page stack) and the
/// full-screen levels page of one shared student. The host's role gate keeps
/// students out of every /counselor path (FR0.3).
List<RouteBase> counselorRoutes() => [
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => CounselorShell(shell: shell),
    branches: [
      _tab(CounselorPaths.home, const CounselorHomeTab()),
      _tab(CounselorPaths.sessions, const CounselorSessionsTab()),
      _tab(CounselorPaths.students, const CounselorStudentsTab()),
      _tab(CounselorPaths.notes, const CounselorNotesTab()),
      _tab(CounselorPaths.profile, const CounselorProfileTab()),
    ],
  ),
  GoRoute(
    path: '${CounselorPaths.home}/student/:id',
    builder: (_, state) =>
        StudentLevelsScreen(studentId: state.pathParameters['id']!),
  ),
];

StatefulShellBranch _tab(String path, Widget page) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => page)],
);

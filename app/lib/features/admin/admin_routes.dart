import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/state_views.dart';
import 'admin_paths.dart';
import 'state/admin_session.dart';
import 'ui/accounts_page.dart';
import 'ui/activity_page.dart';
import 'ui/admin_link_screens.dart';
import 'ui/admin_login_screen.dart';
import 'ui/admin_new_password_screen.dart';
import 'ui/admin_shell.dart';
import 'ui/appointments_page.dart';
import 'ui/content_page.dart';
import 'ui/dashboard_page.dart';
import 'ui/reports_page.dart';

/// The admin portal's pages. Not signed in as an admin → the login page;
/// every other page sits in the shell with the side menu.
GoRouter buildAdminRouter(AdminSession session, {String? initial}) {
  Page<void> page(Widget child) => NoTransitionPage(child: child);
  return GoRouter(
    initialLocation: initial ?? AdminPaths.dashboard,
    refreshListenable: session,
    redirect: (context, state) {
      final at = state.matchedLocation;
      return switch (session.gate) {
        AdminGate.checking =>
          at == AdminPaths.checking ? null : AdminPaths.checking,
        AdminGate.signedOut => at == AdminPaths.login ? null : AdminPaths.login,
        AdminGate.newPassword =>
          at == AdminPaths.newPassword ? null : AdminPaths.newPassword,
        AdminGate.emailConfirmed =>
          at == AdminPaths.emailConfirmed ? null : AdminPaths.emailConfirmed,
        AdminGate.linkProblem =>
          at == AdminPaths.linkProblem ? null : AdminPaths.linkProblem,
        AdminGate.admin =>
          at == AdminPaths.login ||
                  at == AdminPaths.checking ||
                  at == AdminPaths.newPassword ||
                  at == AdminPaths.emailConfirmed ||
                  at == AdminPaths.linkProblem
              ? AdminPaths.dashboard
              : null,
      };
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => AdminPaths.dashboard),
      GoRoute(
        path: AdminPaths.login,
        pageBuilder: (_, _) => page(const AdminLoginScreen()),
      ),
      GoRoute(
        path: AdminPaths.newPassword,
        pageBuilder: (_, _) => page(const AdminNewPasswordScreen()),
      ),
      GoRoute(
        path: AdminPaths.emailConfirmed,
        pageBuilder: (_, _) => page(const AdminEmailConfirmedScreen()),
      ),
      GoRoute(
        path: AdminPaths.linkProblem,
        pageBuilder: (_, _) => page(const AdminLinkProblemScreen()),
      ),
      GoRoute(
        path: AdminPaths.checking,
        pageBuilder: (_, _) => page(const Scaffold(body: LoadingView())),
      ),
      ShellRoute(
        pageBuilder: (context, state, child) =>
            page(AdminShell(location: state.matchedLocation, child: child)),
        routes: [
          GoRoute(
            path: AdminPaths.dashboard,
            pageBuilder: (_, _) => page(const DashboardPage()),
          ),
          GoRoute(
            path: AdminPaths.accounts,
            pageBuilder: (_, _) => page(const AccountsPage()),
          ),
          GoRoute(
            path: AdminPaths.content,
            pageBuilder: (_, _) => page(const ContentPage()),
          ),
          GoRoute(
            path: AdminPaths.appointments,
            pageBuilder: (_, _) => page(const AppointmentsPage()),
          ),
          GoRoute(
            path: AdminPaths.reports,
            pageBuilder: (_, _) => page(const ReportsPage()),
          ),
          GoRoute(
            path: AdminPaths.activity,
            pageBuilder: (_, _) => page(const ActivityPage()),
          ),
        ],
      ),
    ],
  );
}

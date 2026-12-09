import 'package:flutter/material.dart';

/// Admin portal pages (web). One place for the paths and the side menu.
class AdminPaths {
  const AdminPaths._();

  static const login = '/login';
  static const checking = '/checking';
  static const newPassword = '/new-password';
  static const emailConfirmed = '/email-confirmed';
  static const linkProblem = '/link-problem';
  static const dashboard = '/dashboard';
  static const accounts = '/accounts';
  static const content = '/content';
  static const appointments = '/appointments';
  static const reports = '/reports';
  static const activity = '/activity';
}

typedef AdminSection = ({String path, String label, IconData icon});

const adminSections = <AdminSection>[
  (
    path: AdminPaths.dashboard,
    label: 'Dashboard',
    icon: Icons.space_dashboard_outlined,
  ),
  (
    path: AdminPaths.accounts,
    label: 'Users & roles',
    icon: Icons.manage_accounts_outlined,
  ),
  (
    path: AdminPaths.content,
    label: 'Content',
    icon: Icons.library_books_outlined,
  ),
  (
    path: AdminPaths.appointments,
    label: 'Appointments',
    icon: Icons.event_note_outlined,
  ),
  (path: AdminPaths.reports, label: 'Reports', icon: Icons.flag_outlined),
  (
    path: AdminPaths.activity,
    label: 'Audit log',
    icon: Icons.fact_check_outlined,
  ),
];

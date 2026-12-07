import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/mindease_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../home/home.dart' show NotificationBell;
import '../data/counselor_api.dart';
import '../state/counselor_providers.dart';
import 'waiting_view.dart';

/// The counselor portal (Umayya's counsellor_dashboard.dart): green header
/// with the bell, bottom tabs Home · Sessions · Students · Notes · Profile.
/// A counselor the admin has not verified yet sees only the waiting screen.
class CounselorShell extends ConsumerWidget {
  const CounselorShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final access = ref.watch(portalAccessProvider);
    final open = access.value is PortalOpen;
    final (title, subtitle) = !open
        ? (l10n.counselorPortalTitle, l10n.counselorPortalSub)
        : switch (shell.currentIndex) {
            0 => (l10n.counselorPortalTitle, l10n.counselorPortalSub),
            1 => (l10n.cTabSessions, l10n.cSessionsSub),
            2 => (l10n.cTabStudents, l10n.cStudentsSub),
            3 => (l10n.cTabNotes, l10n.cNotesSub),
            _ => (l10n.tabProfile, l10n.cProfileSub),
          };
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      body: Column(
        children: [
          MindEaseHeader(
            title: title,
            subtitle: subtitle,
            trailing: open ? const NotificationBell(forCounselor: true) : null,
          ),
          Expanded(
            child: access.when(
              loading: () => LoadingView(message: l10n.commonLoading),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(portalAccessProvider),
              ),
              data: (a) => switch (a) {
                PortalOpen() => shell,
                PortalWaiting(:final profile) => WaitingForApprovalView(
                  profile: profile,
                ),
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: !open
          ? null
          : BottomNavigationBar(
              key: const ValueKey('counselor-tabs'),
              currentIndex: shell.currentIndex,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white,
              selectedItemColor: AppColors.teal,
              unselectedItemColor: AppColors.textGray,
              onTap: (i) =>
                  shell.goBranch(i, initialLocation: i == shell.currentIndex),
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home),
                  label: l10n.tabHome,
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.calendar_today_outlined),
                  activeIcon: const Icon(Icons.calendar_today),
                  label: l10n.cTabSessions,
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.people_alt_outlined),
                  activeIcon: const Icon(Icons.people_alt),
                  label: l10n.cTabStudents,
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.description_outlined),
                  activeIcon: const Icon(Icons.description),
                  label: l10n.cTabNotes,
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.person_outline),
                  activeIcon: const Icon(Icons.person),
                  label: l10n.tabProfile,
                ),
              ],
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/me.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/mindease_header.dart';
import '../../../core/widgets/state_views.dart';
import 'notification_bell.dart';

/// The student's home: Umayya's green header + bottom tabs
/// Home · Habits · Library · Care · Profile (student_dashboard.dart).
/// Each tab keeps its own page stack ([StatefulNavigationShell]).
class StudentShell extends ConsumerWidget {
  const StudentShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(meProvider);
    // "Hello, Ali" / "السلام علیکم، علی" / "Assalam o Alaikum, Ali";
    // plain "Hello" while the name is unknown.
    final first = me.value?.firstName ?? '';
    final hello = first.isEmpty ? l10n.homeHello : l10n.homeHelloName(first);
    final (title, subtitle) = switch (shell.currentIndex) {
      0 => (hello, l10n.homeHelloSub),
      1 => (l10n.tabHabitsTitle, l10n.tabHabitsSub),
      2 => (l10n.tabLibraryTitle, l10n.tabLibrarySub),
      3 => (l10n.tabCareTitle, l10n.tabCareSub),
      _ => (l10n.tabProfileTitle, l10n.tabProfileSub),
    };
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      body: Column(
        children: [
          MindEaseHeader(
            title: title,
            subtitle: subtitle,
            trailing: const NotificationBell(),
          ),
          Expanded(
            child: me.when(
              loading: () => LoadingView(message: l10n.commonLoading),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(meProvider),
              ),
              data: (_) => shell,
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        key: const ValueKey('bottom-tabs'),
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
            icon: const Icon(Icons.bar_chart_outlined),
            activeIcon: const Icon(Icons.bar_chart),
            label: l10n.tabHabits,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.menu_book_outlined),
            activeIcon: const Icon(Icons.menu_book),
            label: l10n.tabLibrary,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.favorite_outline),
            activeIcon: const Icon(Icons.favorite),
            label: l10n.tabCare,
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

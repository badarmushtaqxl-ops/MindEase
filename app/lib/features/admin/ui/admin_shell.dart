import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand.dart';
import '../admin_paths.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';

/// Laptop: a fixed dark green side menu (her React portal's layout).
/// Narrow window: an app bar with the same menu in a drawer.
class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.location, required this.child});

  static const wideFrom = 960.0;

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = MediaQuery.sizeOf(context).width >= wideFrom;
    final current = adminSections.firstWhere(
      (s) => location.startsWith(s.path),
      orElse: () => adminSections.first,
    );
    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(width: 248, child: _SideMenu(current: current.path)),
            Expanded(child: child),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(current.label),
        backgroundColor: AppColors.cream,
      ),
      drawer: Drawer(
        width: 260,
        child: _SideMenu(current: current.path, inDrawer: true),
      ),
      body: child,
    );
  }
}

class _SideMenu extends ConsumerWidget {
  const _SideMenu({required this.current, this.inDrawer = false});

  final String current;
  final bool inDrawer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(adminCountsProvider).value;
    final session = ref.watch(adminSessionProvider);
    int? badge(String path) => switch (path) {
      AdminPaths.reports => counts?['open_reports'],
      AdminPaths.accounts => counts?['counselors_waiting'],
      _ => null,
    };
    return Container(
      color: AppColors.teal,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              MindEaseBrandLogo(size: 40, light: true, showWordmark: false),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MindEase',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'ADMIN PORTAL',
                      style: TextStyle(
                        color: AppColors.tealLight,
                        fontSize: 11,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white24, height: 32),
          for (final s in adminSections)
            _MenuItem(
              section: s,
              selected: s.path == current,
              badge: badge(s.path),
              onTap: () {
                if (inDrawer) Navigator.of(context).pop();
                context.go(s.path);
              },
            ),
          const Spacer(),
          if (session.email != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 8),
              child: Text(
                session.email!,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.tealLight,
                  fontSize: 12,
                ),
              ),
            ),
          TextButton.icon(
            key: const ValueKey('admin-logout'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              alignment: Alignment.centerLeft,
            ),
            onPressed: () async {
              final ok = await confirmAction(
                context,
                title: 'Log out?',
                message: 'You will go back to the admin login.',
                confirm: 'Log out',
              );
              if (ok) await session.signOut();
            },
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.section,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final AdminSection section;
  final bool selected;
  final int? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = section.path.substring(1);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected
            ? Colors.white.withValues(alpha: 0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('nav-$name'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(
                  section.icon,
                  size: 20,
                  color: selected ? Colors.white : AppColors.tealLight,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.label,
                    style: TextStyle(
                      color: selected ? Colors.white : const Color(0xFFC5D8CF),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (badge != null && badge! > 0)
                  Container(
                    key: ValueKey('badge-$name'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

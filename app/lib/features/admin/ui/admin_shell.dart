import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/widgets/brand.dart';
import '../admin_paths.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';

/// The portal frame: a dark green side menu with icons, a top bar with the
/// page title, search and the admin's profile menu (logout).
/// ≥ 1200 px: full side menu · 900–1200: icons only · < 900: menu in a drawer.
class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.location, required this.child});

  static const fullFrom = 1200.0;
  static const railFrom = 900.0;

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final width = MediaQuery.sizeOf(context).width;
    final current = adminSections.firstWhere(
      (s) => location.startsWith(s.path),
      orElse: () => adminSections.first,
    );
    final body = Column(
      children: [
        _TopBar(
          title: current.label,
          location: current.path,
          showMenuButton: width < railFrom,
        ),
        Expanded(child: child),
      ],
    );
    if (width < railFrom) {
      return Scaffold(
        backgroundColor: t.canvas,
        drawer: Drawer(
          width: 264,
          backgroundColor: t.sidebar,
          child: _SideMenu(current: current.path, inDrawer: true),
        ),
        body: body,
      );
    }
    final compact = width < fullFrom;
    return Scaffold(
      backgroundColor: t.canvas,
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: compact ? 84 : 256,
            child: _SideMenu(current: current.path, compact: compact),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _TopBar extends ConsumerStatefulWidget {
  const _TopBar({
    required this.title,
    required this.location,
    required this.showMenuButton,
  });

  final String title;
  final String location;
  final bool showMenuButton;

  @override
  ConsumerState<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends ConsumerState<_TopBar> {
  late final _search = TextEditingController(
    text: ref.read(adminSearchProvider),
  );

  /// Pages that filter by the search text; elsewhere search opens Accounts.
  static const _searchable = {AdminPaths.accounts, AdminPaths.content};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit(String q) {
    ref.read(adminSearchProvider.notifier).set(q);
    if (!_searchable.contains(widget.location)) {
      context.go(AdminPaths.accounts);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(bottom: BorderSide(color: t.border)),
      ),
      child: Row(
        children: [
          if (widget.showMenuButton)
            Builder(
              builder: (context) => IconButton(
                key: const ValueKey('admin-menu'),
                tooltip: 'Menu',
                icon: Icon(Icons.menu_rounded, color: t.text),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          Expanded(
            child: Text(
              widget.title,
              key: const ValueKey('page-title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.text,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (wide)
            SizedBox(
              width: 300,
              height: 42,
              child: TextField(
                key: const ValueKey('admin-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: (q) {
                  if (_searchable.contains(widget.location)) {
                    ref.read(adminSearchProvider.notifier).set(q);
                  }
                },
                onSubmitted: _submit,
                style: TextStyle(color: t.text, fontSize: 14),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: widget.location == AdminPaths.content
                      ? 'Search content…'
                      : 'Search accounts…',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: t.textMuted,
                  ),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _search.clear();
                            ref.read(adminSearchProvider.notifier).set('');
                            setState(() {});
                          },
                        ),
                  filled: true,
                  fillColor: t.surfaceMuted,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AdminTokens.radiusSmall,
                    ),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          const SizedBox(width: 12),
          const _ProfileMenu(),
        ],
      ),
    );
  }
}

class _ProfileMenu extends ConsumerWidget {
  const _ProfileMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final session = ref.watch(adminSessionProvider);
    final email = session.email ?? 'Admin';
    return PopupMenuButton<String>(
      key: const ValueKey('admin-profile'),
      tooltip: 'Account',
      offset: const Offset(0, 52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AdminTokens.radiusSmall),
      ),
      color: t.surface,
      onSelected: (v) async {
        if (v != 'logout') return;
        final ok = await confirmAction(
          context,
          title: 'Log out?',
          message: 'You will go back to the admin login.',
          confirm: 'Log out',
        );
        if (ok) await session.signOut();
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Signed in as admin',
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
              Text(
                email,
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          key: const ValueKey('admin-logout'),
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 18, color: t.danger),
              const SizedBox(width: 10),
              Text('Log out', style: TextStyle(color: t.danger)),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
        decoration: BoxDecoration(
          border: Border.all(color: t.border),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: t.accent,
              child: Text(
                email[0].toUpperCase(),
                style: TextStyle(
                  color: t.onAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.expand_more_rounded, size: 18, color: t.textMuted),
          ],
        ),
      ),
    );
  }
}

class _SideMenu extends ConsumerWidget {
  const _SideMenu({
    required this.current,
    this.inDrawer = false,
    this.compact = false,
  });

  final String current;
  final bool inDrawer;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final counts = ref.watch(adminCountsProvider).value;
    int? badge(String path) => switch (path) {
      AdminPaths.reports => counts?['open_reports'],
      AdminPaths.accounts => counts?['counselors_waiting'],
      _ => null,
    };
    return Container(
      color: t.sidebar,
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 16,
        22,
        compact ? 12 : 16,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact)
            const Center(
              child: MindEaseBrandLogo(
                size: 40,
                light: true,
                showWordmark: false,
              ),
            )
          else
            Row(
              children: [
                const MindEaseBrandLogo(
                  size: 40,
                  light: true,
                  showWordmark: false,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MindEase',
                        style: TextStyle(
                          color: t.sidebarText,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'ADMIN PORTAL',
                        style: TextStyle(
                          color: t.sidebarTextMuted,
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
          Divider(color: t.sidebarActive, height: 36),
          for (final s in adminSections)
            _MenuItem(
              section: s,
              selected: s.path == current,
              badge: badge(s.path),
              compact: compact,
              onTap: () {
                if (inDrawer) Navigator.of(context).pop();
                context.go(s.path);
              },
            ),
          const Spacer(),
          if (!compact)
            Text(
              'Counts only — no diaries, chats or\nindividual results.',
              style: TextStyle(color: t.sidebarTextMuted, fontSize: 11.5),
            ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatefulWidget {
  const _MenuItem({
    required this.section,
    required this.selected,
    required this.onTap,
    required this.compact,
    this.badge,
  });

  final AdminSection section;
  final bool selected;
  final bool compact;
  final int? badge;
  final VoidCallback onTap;

  @override
  State<_MenuItem> createState() => _MenuItemState();
}

class _MenuItemState extends State<_MenuItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = widget.section.path.substring(1);
    final on = widget.selected;
    final hasBadge = widget.badge != null && widget.badge! > 0;
    final badge = Container(
      key: ValueKey('badge-$name'),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: t.badge,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${widget.badge}',
        style: TextStyle(
          color: t.onBadge,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final icon = Icon(
      widget.section.icon,
      size: 21,
      color: on || _hover ? t.sidebarText : t.sidebarTextMuted,
    );
    final item = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Material(
          color: on
              ? t.sidebarActive
              : (_hover ? t.sidebarActive.withValues(alpha: 0.08) : null) ??
                    Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: ValueKey('nav-$name'),
            borderRadius: BorderRadius.circular(14),
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 0 : 14,
                vertical: 11,
              ),
              child: widget.compact
                  ? Center(
                      child: hasBadge
                          ? Badge(
                              backgroundColor: t.badge,
                              label: Text('${widget.badge}'),
                              child: icon,
                            )
                          : icon,
                    )
                  : Row(
                      children: [
                        icon,
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.section.label,
                            style: TextStyle(
                              color: on || _hover
                                  ? t.sidebarText
                                  : t.sidebarTextMuted,
                              fontWeight: on
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (hasBadge) badge,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
    // The active page: a small gold marker on the left edge.
    final marked = Stack(
      children: [
        item,
        if (on)
          Positioned(
            left: 0,
            top: 10,
            bottom: 14,
            child: Container(
              key: ValueKey('nav-active-$name'),
              width: 4,
              decoration: BoxDecoration(
                color: t.gold,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
      ],
    );
    return widget.compact
        ? Tooltip(message: widget.section.label, child: marked)
        : marked;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/change_password_form.dart';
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
    final account = ref.watch(myAccountProvider).value;
    final email = account?.email ?? session.email ?? '';
    final name = (account?.fullName ?? '').isNotEmpty
        ? account!.fullName
        : 'Admin';
    final wide = MediaQuery.sizeOf(context).width >= 700;

    Future<void> onSelected(String v) async {
      switch (v) {
        case 'profile':
          await showDialog<void>(
            context: context,
            builder: (_) => const _MyProfileDialog(),
          );
        case 'password':
          await showDialog<void>(
            context: context,
            builder: (_) => const _ChangePasswordDialog(),
          );
        case 'logout':
          final ok = await confirmAction(
            context,
            title: 'Sign out?',
            message: 'You will go back to the admin sign-in page.',
            confirm: 'Sign out',
          );
          if (ok) await session.signOut();
        case 'everywhere':
          final ok = await confirmAction(
            context,
            title: 'Sign out everywhere?',
            message:
                'This ends your admin session on every computer and phone, '
                'including this one. You then sign in again here.',
            confirm: 'Sign out everywhere',
            danger: true,
          );
          if (!ok || !context.mounted) return;
          await runAction(
            context,
            session.signOutEverywhere,
            done: 'Signed out on every device.',
          );
      }
    }

    PopupMenuItem<String> item(
      String value,
      IconData icon,
      String text, {
      bool danger = false,
    }) => PopupMenuItem<String>(
      key: ValueKey('admin-menu-$value'),
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: danger ? t.danger : t.textMuted),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: danger ? t.danger : t.text),
            ),
          ),
        ],
      ),
    );

    return PopupMenuButton<String>(
      key: const ValueKey('admin-profile'),
      tooltip: 'Your account',
      offset: const Offset(0, 52),
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 340),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AdminTokens.radiusSmall),
      ),
      color: t.surface,
      onSelected: onSelected,
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Row(
            children: [
              InitialsAvatar(name: name, email: email, radius: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      key: const ValueKey('admin-menu-name'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      email,
                      key: const ValueKey('admin-menu-email'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textMuted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 6),
                    const Pill('Admin', tone: Tone.highlight),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        item('profile', Icons.person_outline_rounded, 'My profile'),
        item('password', Icons.lock_reset_rounded, 'Change password'),
        const PopupMenuDivider(),
        item('logout', Icons.logout_rounded, 'Sign out'),
        item(
          'everywhere',
          Icons.devices_other_rounded,
          'Sign out everywhere',
          danger: true,
        ),
      ],
      child: Container(
        padding: EdgeInsets.fromLTRB(4, 4, wide ? 10 : 6, 4),
        decoration: BoxDecoration(
          border: Border.all(color: t.border),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InitialsAvatar(name: name, email: email),
            if (wide) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      key: const ValueKey('admin-top-name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Admin',
                      style: TextStyle(color: t.textMuted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(width: 4),
            Icon(Icons.expand_more_rounded, size: 18, color: t.textMuted),
          ],
        ),
      ),
    );
  }
}

/// My profile: name (same name rules as sign-up), email and role (read only).
class _MyProfileDialog extends ConsumerStatefulWidget {
  const _MyProfileDialog();

  @override
  ConsumerState<_MyProfileDialog> createState() => _MyProfileDialogState();
}

class _MyProfileDialogState extends ConsumerState<_MyProfileDialog> {
  final _name = TextEditingController();
  bool _filled = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(adminApiProvider).renameMe(normalizeName(_name.text));
      ref.invalidate(myAccountProvider);
      if (!mounted) return;
      showAppSnack(context, 'Your name is saved.', kind: SnackKind.success);
      Navigator.pop(context);
      return;
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final account = ref.watch(myAccountProvider);
    final a = account.value;
    if (a != null && !_filled) {
      _filled = true;
      _name.text = a.fullName;
    }
    final valid = isValidName(_name.text);
    Widget fact(String label, String value, String key) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(label, style: TextStyle(color: t.textMuted)),
          ),
          Expanded(
            child: Text(
              value,
              key: ValueKey(key),
              style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return AlertDialog(
      key: const ValueKey('my-profile'),
      title: const Text('My profile'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 360, maxWidth: 420),
        child: a == null
            ? (account.hasError
                  ? ErrorState(
                      error: account.error!,
                      onRetry: () => ref.invalidate(myAccountProvider),
                    )
                  : const SizedBox(
                      height: 120,
                      child: Center(child: CircularProgressIndicator()),
                    ))
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      InitialsAvatar(
                        name: _name.text,
                        email: a.email,
                        radius: 26,
                      ),
                      const SizedBox(width: 14),
                      const Pill('Admin', tone: Tone.highlight),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    key: const ValueKey('my-name'),
                    controller: _name,
                    onChanged: (_) => setState(() => _error = null),
                    decoration: InputDecoration(
                      labelText: 'Full name',
                      errorText: _name.text.isEmpty || valid
                          ? null
                          : 'Letters and single spaces only (2–50).',
                    ),
                  ),
                  fact('Email', a.email ?? '—', 'my-email'),
                  fact('Role', 'Admin', 'my-role'),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: t.danger)),
                  ],
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          key: const ValueKey('my-save'),
          onPressed:
              a == null ||
                  _busy ||
                  !valid ||
                  normalizeName(_name.text) == a.fullName
              ? null
              : _save,
          child: Text(_busy ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }
}

/// Change password: current, new (strength bar), confirm — with eyes.
class _ChangePasswordDialog extends ConsumerWidget {
  const _ChangePasswordDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final session = ref.read(adminSessionProvider);
    return AlertDialog(
      key: const ValueKey('admin-change-password'),
      title: const Text('Change password'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 360, maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'At least 8 characters with a capital letter, a small letter, '
                'a number and a special character.',
                style: TextStyle(color: t.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ChangePasswordForm(
                onSubmit: session.changePassword,
                onDone: () {
                  showAppSnack(
                    context,
                    'Your password was changed. Use the new one next time.',
                    kind: SnackKind.success,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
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
              icon: s.icon,
              label: s.label,
              name: s.path.substring(1),
              selected: s.path == current,
              badge: badge(s.path),
              compact: compact,
              onTap: () {
                if (inDrawer) Navigator.of(context).pop();
                context.go(s.path);
              },
            ),
          const Spacer(),
          Divider(color: t.sidebarActive, height: 24, thickness: 1),
          _MenuItem(
            icon: Icons.logout_rounded,
            label: 'Log out',
            name: 'logout',
            selected: false,
            compact: compact,
            onTap: () => _logOut(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _logOut(BuildContext context, WidgetRef ref) async {
    final session = ref.read(adminSessionProvider);
    final ok = await confirmAction(
      context,
      title: 'Log out of MindEase Admin?',
      message: 'You will go back to the admin sign-in page.',
      confirm: 'Log out',
    );
    if (!ok) return;
    if (inDrawer && context.mounted) Navigator.of(context).pop();
    await session.signOut();
  }
}

class _MenuItem extends StatefulWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.name,
    required this.selected,
    required this.onTap,
    required this.compact,
    this.badge,
  });

  final IconData icon;
  final String label;

  /// Key part: `nav-<name>`.
  final String name;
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
    final name = widget.name;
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
      widget.icon,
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
                            widget.label,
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
        ? Tooltip(message: widget.label, child: marked)
        : marked;
  }
}

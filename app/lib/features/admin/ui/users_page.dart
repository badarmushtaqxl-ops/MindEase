import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/app_snack.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';
import 'audit_actions.dart';

/// Users & roles: every account with its role, status, last login and join
/// date; search, filters, sort and paging; Edit (name, student ↔ counsellor),
/// Reset password (email), Disable / Enable; "Pending requests" for
/// counsellors waiting for approval. Never results, diaries, chats or notes.
class UsersPage extends ConsumerStatefulWidget {
  const UsersPage({super.key});

  @override
  ConsumerState<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends ConsumerState<UsersPage> {
  late final _search = TextEditingController(
    text: ref.read(adminSearchProvider),
  );
  String? _role;
  String? _status;
  String _sort = 'joined';
  int _page = 0;
  bool _pendingTab = false;

  UserQuery get _query => (
    q: ref.watch(adminSearchProvider),
    role: _role,
    status: _status,
    sort: _sort,
    page: _page,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    ref.invalidate(usersProvider);
    ref.invalidate(pendingCounselorsProvider);
    ref.invalidate(adminCountsProvider);
  }

  void _filter(VoidCallback change) => setState(() {
    change();
    _page = 0;
  });

  @override
  Widget build(BuildContext context) {
    // The top bar search and this page's search box are the same text.
    ref.listen(adminSearchProvider, (_, q) {
      if (_search.text != q) _search.text = q;
      setState(() => _page = 0);
    });
    final data = ref.watch(usersProvider(_query));
    final pending = ref.watch(pendingCounselorsProvider);
    final waiting = pending.value?.length ?? 0;
    return AdminPage(
      subtitle: 'Accounts, roles and sign-in status — never wellbeing data',
      actions: [
        LiveRefresh(onRefresh: _reload, updatedAt: data.value?.fetchedAt),
        FilledButton.icon(
          key: const ValueKey('add-user'),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const _ShareSignUpDialog(),
          ),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: const Text('Add user'),
        ),
      ],
      children: [
        _Tabs(
          pending: _pendingTab,
          waiting: waiting,
          onChanged: (p) => setState(() => _pendingTab = p),
        ),
        const SizedBox(height: AdminTokens.gap),
        if (_pendingTab)
          _PendingList(data: pending, onChanged: _reload, onRetry: _reload)
        else ...[
          Panel(child: _toolbar()),
          const SizedBox(height: AdminTokens.gap),
          data.when(
            skipLoadingOnRefresh: true,
            loading: () => const TableSkeleton(),
            error: (e, _) => ErrorState(error: e, onRetry: _reload),
            data: (page) => _table(page),
          ),
        ],
      ],
    );
  }

  Widget _toolbar() {
    final t = context.tokens;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 280,
          child: TextField(
            key: const ValueKey('users-search'),
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: (q) => ref.read(adminSearchProvider.notifier).set(q),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search name or email',
              prefixIcon: Icon(Icons.search_rounded, color: t.textMuted),
            ),
          ),
        ),
        _Choice(
          keyName: 'filter-role',
          value: _role,
          hint: 'All roles',
          options: const {
            'student': 'Students',
            'counselor': 'Counsellors',
            'admin': 'Admins',
          },
          onChanged: (v) => _filter(() => _role = v),
        ),
        _Choice(
          keyName: 'filter-status',
          value: _status,
          hint: 'Any status',
          options: const {'active': 'Active', 'suspended': 'Disabled'},
          onChanged: (v) => _filter(() => _status = v),
        ),
        _Choice(
          keyName: 'sort',
          value: _sort,
          hint: 'Sort',
          options: const {
            'joined': 'Newest first',
            'name': 'Name A–Z',
            'last_login': 'Last login',
          },
          allowNone: false,
          onChanged: (v) => _filter(() => _sort = v ?? 'joined'),
        ),
      ],
    );
  }

  Widget _table(UserPage page) {
    if (page.items.isEmpty) {
      final q = ref.read(adminSearchProvider);
      return Panel(
        child: EmptyState(
          message: q.isEmpty
              ? 'No accounts match these filters.'
              : 'No accounts match "$q".',
          icon: Icons.person_search_outlined,
        ),
      );
    }
    final from = _page * usersPerPage + 1;
    final to = from + page.items.length - 1;
    return Panel(
      title: '${page.total} account(s)',
      icon: Icons.people_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WideTable(
            columns: const [
              'User',
              'Email',
              'Role',
              'Status',
              'Last login',
              'Joined',
              '',
            ],
            rows: [for (final u in page.items) _row(u)],
          ),
          const SizedBox(height: 12),
          _Pager(
            text: '$from–$to of ${page.total}',
            onPrev: _page > 0 ? () => setState(() => _page--) : null,
            onNext: to < page.total ? () => setState(() => _page++) : null,
          ),
        ],
      ),
    );
  }

  DataRow _row(AdminUser u) {
    final t = context.tokens;
    final me = ref.read(adminSessionProvider).myId == u.id;
    return DataRow(
      key: ValueKey('user-${u.id}'),
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InitialsAvatar(name: u.fullName, email: u.email, radius: 15),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(
                  u.fullName.isEmpty ? '—' : u.fullName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (me) ...[const SizedBox(width: 8), const Pill('You')],
            ],
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(u.email ?? '—'),
              if (!u.emailConfirmed) ...[
                const SizedBox(width: 6),
                Tooltip(
                  message: 'The email is not confirmed yet.',
                  child: Icon(
                    Icons.mark_email_unread_outlined,
                    size: 16,
                    color: t.warning,
                  ),
                ),
              ],
            ],
          ),
        ),
        DataCell(_RolePill(u)),
        DataCell(
          Pill(
            u.isActive ? 'Active' : 'Disabled',
            key: ValueKey('status-${u.id}'),
            tone: u.isActive ? Tone.success : Tone.danger,
          ),
        ),
        DataCell(
          Tooltip(
            message: u.lastSignInAt == null
                ? 'Has not logged in yet'
                : dayTimeText(u.lastSignInAt!),
            child: Text(
              lastLoginText(u.lastSignInAt),
              key: ValueKey('last-login-${u.id}'),
            ),
          ),
        ),
        DataCell(Text(dayText(u.createdAt))),
        DataCell(_actions(u, me)),
      ],
    );
  }

  Widget _actions(AdminUser u, bool me) {
    return PopupMenuButton<String>(
      key: ValueKey('actions-${u.id}'),
      tooltip: 'Actions',
      icon: const Icon(Icons.more_horiz_rounded),
      onSelected: (a) => _act(u, a),
      itemBuilder: (_) => [
        if (!u.isAdmin)
          const PopupMenuItem(
            value: 'edit',
            child: _MenuRow(Icons.edit_outlined, 'Edit'),
          ),
        if (u.email != null)
          const PopupMenuItem(
            value: 'reset',
            child: _MenuRow(Icons.forward_to_inbox_outlined, 'Reset password'),
          ),
        if (u.waitingForApproval && u.isActive) ...[
          const PopupMenuItem(
            value: 'approve',
            child: _MenuRow(Icons.verified_outlined, 'Approve'),
          ),
          const PopupMenuItem(
            value: 'reject',
            child: _MenuRow(Icons.person_off_outlined, 'Reject'),
          ),
        ],
        if (u.isCounselor && u.counselorVerified == true)
          const PopupMenuItem(
            value: 'unapprove',
            child: _MenuRow(Icons.remove_moderator_outlined, 'Remove approval'),
          ),
        if (!me)
          PopupMenuItem(
            value: u.isActive ? 'disable' : 'enable',
            child: u.isActive
                ? const _MenuRow(Icons.block_rounded, 'Disable', danger: true)
                : const _MenuRow(Icons.check_circle_outline_rounded, 'Enable'),
          ),
      ],
    );
  }

  Future<void> _act(AdminUser u, String action) async {
    final api = ref.read(adminApiProvider);
    final name = u.fullName.isEmpty ? (u.email ?? 'this account') : u.fullName;
    switch (action) {
      case 'edit':
        final saved = await showDialog<bool>(
          context: context,
          builder: (_) => _EditUserDialog(user: u),
        );
        if (saved == true) _reload();
        return;
      case 'reset':
        final ok = await confirmAction(
          context,
          title: 'Send a reset email to $name?',
          message:
              'MindEase emails ${u.email} a link to choose a new password. '
              'Their current password keeps working until they set a new one.',
          confirm: 'Send email',
        );
        if (!ok || !mounted) return;
        await runAction(
          context,
          () => api.sendPasswordReset(u.id),
          done: 'Reset email sent to ${u.email}.',
        );
        _reload();
        return;
    }
    final (title, message, confirm, done, danger) = switch (action) {
      'disable' => (
        'Disable $name?',
        'They are signed out at once and cannot sign in until you enable the '
            'account again. Their data is kept.',
        'Disable',
        'Account disabled.',
        true,
      ),
      'enable' => (
        'Enable $name?',
        'They can sign in and use MindEase again.',
        'Enable',
        'Account enabled.',
        false,
      ),
      'approve' => (
        'Approve $name?',
        'They can then use the counsellor portal and students can book them.',
        'Approve',
        'Counsellor approved.',
        false,
      ),
      'reject' => (
        'Reject $name?',
        'The account is disabled (it cannot sign in). You can enable it '
            'again later from the users list.',
        'Reject',
        'Counsellor rejected.',
        true,
      ),
      _ => (
        'Remove approval from $name?',
        'They see "waiting for approval" again and cannot be booked.',
        'Remove approval',
        'Approval removed.',
        true,
      ),
    };
    if (!mounted) return;
    final ok = await confirmAction(
      context,
      title: title,
      message: message,
      confirm: confirm,
      danger: danger,
    );
    if (!ok || !mounted) return;
    await runAction(context, () => api.userAction(u.id, action), done: done);
    _reload();
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.text, {this.danger = false});

  final IconData icon;
  final String text;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = danger ? t.danger : t.text;
    return Row(
      children: [
        Icon(icon, size: 18, color: danger ? t.danger : t.textMuted),
        const SizedBox(width: 10),
        Text(text, style: TextStyle(color: color)),
      ],
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill(this.u);

  final AdminUser u;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pill(
          roleLabel(u.role),
          tone: switch (u.role) {
            'admin' => Tone.highlight,
            'counselor' => Tone.accent,
            _ => Tone.info,
          },
        ),
        if (u.isCounselor) ...[
          const SizedBox(width: 6),
          u.counselorVerified == true
              ? const Pill('Verified', tone: Tone.success)
              : const Pill('Waiting', tone: Tone.warning),
        ],
      ],
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.pending,
    required this.waiting,
    required this.onChanged,
  });

  final bool pending;
  final int waiting;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SegmentedButton<bool>(
        key: const ValueKey('users-tabs'),
        showSelectedIcon: false,
        segments: [
          const ButtonSegment(
            value: false,
            icon: Icon(Icons.people_outline, size: 18),
            label: Text('All users', key: ValueKey('tab-all')),
          ),
          ButtonSegment(
            value: true,
            icon: const Icon(Icons.hourglass_top_rounded, size: 18),
            label: Text(
              waiting > 0 ? 'Pending requests ($waiting)' : 'Pending requests',
              key: const ValueKey('tab-pending'),
            ),
          ),
        ],
        selected: {pending},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }
}

/// Counsellors waiting for approval: Approve / Reject.
class _PendingList extends ConsumerWidget {
  const _PendingList({
    required this.data,
    required this.onChanged,
    required this.onRetry,
  });

  final AsyncValue<List<AdminUser>> data;
  final VoidCallback onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    return data.when(
      skipLoadingOnRefresh: true,
      loading: () => const TableSkeleton(),
      error: (e, _) => ErrorState(error: e, onRetry: onRetry),
      data: (list) {
        if (list.isEmpty) {
          return const Panel(
            child: EmptyState(
              message: 'No counsellors are waiting for approval.',
              icon: Icons.verified_outlined,
            ),
          );
        }
        Future<void> act(AdminUser u, bool approve) async {
          final name = u.fullName.isEmpty ? (u.email ?? '') : u.fullName;
          final ok = await confirmAction(
            context,
            title: approve ? 'Approve $name?' : 'Reject $name?',
            message: approve
                ? 'They can then use the counsellor portal and students can '
                      'book them.'
                : 'The account is disabled (it cannot sign in). You can '
                      'enable it again later.',
            confirm: approve ? 'Approve' : 'Reject',
            danger: !approve,
          );
          if (!ok || !context.mounted) return;
          await runAction(
            context,
            () => ref
                .read(adminApiProvider)
                .userAction(u.id, approve ? 'approve' : 'reject'),
            done: approve ? 'Counsellor approved.' : 'Counsellor rejected.',
          );
          onChanged();
        }

        return Panel(
          title: '${list.length} waiting',
          icon: Icons.hourglass_top_rounded,
          child: Column(
            children: [
              for (final u in list)
                Padding(
                  key: ValueKey('pending-${u.id}'),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      InitialsAvatar(name: u.fullName, email: u.email),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.fullName,
                              style: TextStyle(
                                color: t.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${u.email ?? '—'} · asked ${agoText(u.createdAt)}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: t.textMuted,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        key: ValueKey('reject-${u.id}'),
                        style: TextButton.styleFrom(foregroundColor: t.danger),
                        onPressed: () => act(u, false),
                        child: const Text('Reject'),
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        key: ValueKey('approve-${u.id}'),
                        onPressed: () => act(u, true),
                        child: const Text('Approve'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.text, this.onPrev, this.onNext});

  final String text;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          text,
          key: const ValueKey('pager-text'),
          style: TextStyle(color: t.textMuted, fontSize: 13),
        ),
        const SizedBox(width: 8),
        IconButton(
          key: const ValueKey('page-prev'),
          tooltip: 'Previous page',
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        IconButton(
          key: const ValueKey('page-next'),
          tooltip: 'Next page',
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

/// Edit a user: name (letters only) and role student ↔ counsellor. The role
/// is fixed once the account has check-ins or appointments.
class _EditUserDialog extends ConsumerStatefulWidget {
  const _EditUserDialog({required this.user});

  final AdminUser user;

  @override
  ConsumerState<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends ConsumerState<_EditUserDialog> {
  late final _name = TextEditingController(text: widget.user.fullName);
  late String _role = widget.user.role;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid => isValidName(_name.text);

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(adminApiProvider)
          .editUser(
            widget.user.id,
            fullName: normalizeName(_name.text),
            role: _role,
          );
      if (!mounted) return;
      showAppSnack(context, 'Changes saved.', kind: SnackKind.success);
      Navigator.pop(context, true);
      return;
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final u = widget.user;
    return AlertDialog(
      title: const Text('Edit user'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 360, maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(u.email ?? '', style: TextStyle(color: t.textMuted)),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('edit-name'),
              controller: _name,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                labelText: 'Full name',
                errorText: _name.text.isEmpty || _valid
                    ? null
                    : 'Letters and single spaces only (2–50).',
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const ValueKey('edit-role'),
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: const [
                DropdownMenuItem(value: 'student', child: Text('Student')),
                DropdownMenuItem(value: 'counselor', child: Text('Counsellor')),
              ],
              onChanged: u.hasData
                  ? null
                  : (v) => setState(() => _role = v ?? _role),
            ),
            if (u.hasData) ...[
              const SizedBox(height: 8),
              Text(
                'The role cannot change: this account already has check-ins '
                'or appointments.',
                key: const ValueKey('role-locked'),
                style: TextStyle(color: t.textMuted, fontSize: 12.5),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const ValueKey('edit-error'),
                style: TextStyle(color: t.danger),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('edit-save'),
          onPressed: _busy || !_valid ? null : _save,
          child: Text(_busy ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }
}

/// "Add user": accounts are never made by the admin (no admin from the UI,
/// no service key in the backend). Students and counsellors sign up
/// themselves; counsellors then appear under Pending requests.
class _ShareSignUpDialog extends StatelessWidget {
  const _ShareSignUpDialog();

  static const instructions =
      'Join MindEase:\n'
      '1. Open ${AppConfig.signupLink}\n'
      '2. Tap "Create account" (counsellors: "I am a counsellor").\n'
      '3. Fill in your details and confirm the email we send you.\n'
      'Counsellors can use the portal after the admin approves them.';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Future<void> copy(String text, String done) async {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) {
        showAppSnack(context, done, kind: SnackKind.success);
      }
    }

    return AlertDialog(
      key: const ValueKey('share-signup'),
      title: const Text('Share the sign-up link'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Students and counsellors create their own account, so only '
              'they know their password. New counsellors then wait under '
              '"Pending requests" until you approve them. Admin accounts are '
              'never made here.',
              style: TextStyle(color: t.textMuted),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: t.surfaceMuted,
                borderRadius: BorderRadius.circular(AdminTokens.radiusSmall),
              ),
              child: Row(
                children: [
                  Icon(Icons.link_rounded, color: t.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SelectableText(
                      AppConfig.signupLink,
                      key: const ValueKey('signup-link'),
                      style: TextStyle(
                        color: t.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const ValueKey('copy-link'),
                    onPressed: () => copy(AppConfig.signupLink, 'Link copied.'),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy link'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey('copy-instructions'),
              onPressed: () => copy(instructions, 'Instructions copied.'),
              icon: const Icon(Icons.content_copy_rounded, size: 16),
              label: const Text('Copy short instructions'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.keyName,
    required this.value,
    required this.hint,
    required this.options,
    required this.onChanged,
    this.allowNone = true,
  });

  final String keyName;
  final String? value;
  final String hint;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;
  final bool allowNone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: DropdownButtonFormField<String?>(
        key: ValueKey(keyName),
        initialValue: value,
        isExpanded: true,
        decoration: const InputDecoration(isDense: true),
        items: [
          if (allowNone) DropdownMenuItem(value: null, child: Text(hint)),
          for (final e in options.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';

/// Accounts: approve counsellors (this replaces the manual SQL approval),
/// deactivate / reactivate anyone. Name, email, role, status and join date
/// only — never results, diaries, chats or notes.
class AccountsPage extends ConsumerStatefulWidget {
  const AccountsPage({super.key});

  @override
  ConsumerState<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends ConsumerState<AccountsPage> {
  String? _role;
  String? _status;
  String _q = '';
  bool _waitingOnly = false;
  final _search = TextEditingController();

  AccountFilter get _filter => (role: _role, status: _status, q: _q);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    ref.invalidate(accountsProvider(_filter));
    ref.invalidate(adminCountsProvider);
  }

  Future<void> _act(Account a, String action) async {
    final (title, message, confirm, done, danger) = switch (action) {
      'approve' => (
        'Approve ${a.fullName}?',
        'They can then use the counsellor portal and students can book them.',
        'Approve',
        'Counsellor approved.',
        false,
      ),
      'unapprove' => (
        'Remove approval from ${a.fullName}?',
        'They will see the "waiting for approval" screen again and cannot '
            'be booked.',
        'Remove approval',
        'Approval removed.',
        true,
      ),
      'deactivate' => (
        'Deactivate ${a.fullName}?',
        'They can no longer sign in or use MindEase. Their data is kept and '
            'you can reactivate the account later.',
        'Deactivate',
        'Account deactivated.',
        true,
      ),
      _ => (
        'Reactivate ${a.fullName}?',
        'They can sign in and use MindEase again.',
        'Reactivate',
        'Account reactivated.',
        false,
      ),
    };
    final ok = await confirmAction(
      context,
      title: title,
      message: message,
      confirm: confirm,
      danger: danger,
    );
    if (!ok || !mounted) return;
    await runAction(
      context,
      () => ref.read(adminApiProvider).accountAction(a.id, action),
      done: done,
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(accountsProvider(_filter));
    return AdminPage(
      title: 'Accounts',
      subtitle: 'Approve counsellors and deactivate accounts',
      actions: [RefreshButton(onPressed: _reload)],
      children: [
        Panel(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  key: const ValueKey('accounts-search'),
                  controller: _search,
                  decoration: InputDecoration(
                    hintText: 'Search name or email',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _q.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() {
                              _search.clear();
                              _q = '';
                            }),
                          ),
                  ),
                  onSubmitted: (v) => setState(() => _q = v.trim()),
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
                onChanged: (v) => setState(() => _role = v),
              ),
              _Choice(
                keyName: 'filter-status',
                value: _status,
                hint: 'Any status',
                options: const {'active': 'Active', 'suspended': 'Suspended'},
                onChanged: (v) => setState(() => _status = v),
              ),
              FilterChip(
                key: const ValueKey('filter-waiting'),
                label: const Text('Waiting for approval'),
                selected: _waitingOnly,
                onSelected: (v) => setState(() => _waitingOnly = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        data.when(
          loading: () => const SizedBox(height: 240, child: LoadingView()),
          error: (e, _) => ErrorView(error: e, onRetry: _reload),
          data: (all) {
            final list = _waitingOnly
                ? all.where((a) => a.waitingForApproval).toList()
                : all;
            if (list.isEmpty) {
              return const Panel(
                child: EmptyView(
                  message: 'No accounts match these filters.',
                  icon: Icons.person_search_outlined,
                ),
              );
            }
            return Panel(
              title: '${list.length} account(s)',
              child: WideTable(
                columns: const [
                  'Name',
                  'Email',
                  'Role',
                  'Status',
                  'Joined',
                  'Actions',
                ],
                rows: [for (final a in list) _row(a)],
              ),
            );
          },
        ),
      ],
    );
  }

  DataRow _row(Account a) {
    return DataRow(
      key: ValueKey('account-${a.id}'),
      cells: [
        DataCell(
          Text(a.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataCell(Text(a.email ?? '—')),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(switch (a.role) {
                'counselor' => 'Counsellor',
                'admin' => 'Admin',
                _ => 'Student',
              }),
              if (a.isCounselor) ...[
                const SizedBox(width: 8),
                a.counselorVerified == true
                    ? const Pill('Verified', color: AppColors.green)
                    : const Pill('Waiting', color: AppColors.amber),
              ],
            ],
          ),
        ),
        DataCell(Pill.status(a.status)),
        DataCell(Text(dayText(a.createdAt))),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (a.isCounselor && a.counselorVerified != true)
                FilledButton(
                  key: ValueKey('approve-${a.id}'),
                  onPressed: () => _act(a, 'approve'),
                  child: const Text('Approve'),
                ),
              if (a.isCounselor && a.counselorVerified == true)
                TextButton(
                  key: ValueKey('unapprove-${a.id}'),
                  onPressed: () => _act(a, 'unapprove'),
                  child: const Text('Remove approval'),
                ),
              if (a.isActive)
                TextButton(
                  key: ValueKey('deactivate-${a.id}'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.redText,
                  ),
                  onPressed: () => _act(a, 'deactivate'),
                  child: const Text('Deactivate'),
                )
              else
                TextButton(
                  key: ValueKey('reactivate-${a.id}'),
                  onPressed: () => _act(a, 'reactivate'),
                  child: const Text('Reactivate'),
                ),
            ],
          ),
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
  });

  final String keyName;
  final String? value;
  final String hint;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      child: DropdownButtonFormField<String?>(
        key: ValueKey(keyName),
        initialValue: value,
        isExpanded: true,
        decoration: const InputDecoration(isDense: true),
        items: [
          DropdownMenuItem(value: null, child: Text(hint)),
          for (final e in options.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

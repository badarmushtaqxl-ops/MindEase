import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_client.dart';
import '../../../core/download/save_text_file.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../core/widgets/app_snack.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';
import 'audit_actions.dart';

/// Audit log: every account action — who, what, when — plus the admin's own
/// content actions. Filters (action, last 7 / 30 / 90 days), search, paging
/// and Export CSV. Never stress results, answers, diaries, chats, counsellor
/// notes or IP addresses (the backend has none of them in this list).
class AuditLogPage extends ConsumerStatefulWidget {
  const AuditLogPage({super.key});

  @override
  ConsumerState<AuditLogPage> createState() => _AuditLogPageState();
}

class _AuditLogPageState extends ConsumerState<AuditLogPage> {
  final _search = TextEditingController();
  String? _action;
  int _days = 30;
  int _page = 0;
  String _q = '';
  bool _exporting = false;

  AuditQuery get _query => (action: _action, q: _q, days: _days, page: _page);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => ref.invalidate(auditProvider);

  void _filter(VoidCallback change) => setState(() {
    change();
    _page = 0;
  });

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final all = await ref
          .read(adminApiProvider)
          .audit(action: _action, q: _q, days: _days, limit: 500);
      final csv = auditCsv(all.items);
      final name =
          'mindease-audit-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.csv';
      final saved = await saveTextFile(name, csv);
      if (!mounted) return;
      if (saved) {
        showAppSnack(
          context,
          'Saved $name (${all.items.length} line(s)).',
          kind: SnackKind.success,
        );
      } else {
        await Clipboard.setData(ClipboardData(text: csv));
        if (mounted) {
          showAppSnack(context, 'CSV copied.', kind: SnackKind.success);
        }
      }
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message, kind: SnackKind.error);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(auditProvider(_query));
    return AdminPage(
      subtitle: 'Every account action: who, what, when',
      actions: [
        LiveRefresh(onRefresh: _reload, updatedAt: data.value?.fetchedAt),
        OutlinedButton.icon(
          key: const ValueKey('audit-export'),
          onPressed: _exporting ? null : _export,
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text(_exporting ? 'Exporting…' : 'Export CSV'),
        ),
      ],
      children: [
        const PrivacyNote(
          text:
              'Account actions only. Stress results, answers, diaries, chats, '
              'counsellor notes and IP addresses are never shown. Failed '
              'logins are not listed: Supabase does not record them in the '
              'database.',
        ),
        const SizedBox(height: AdminTokens.gap),
        Panel(child: _toolbar()),
        const SizedBox(height: AdminTokens.gap),
        data.when(
          skipLoadingOnRefresh: true,
          loading: () => const TableSkeleton(),
          error: (e, _) => ErrorState(error: e, onRetry: _reload),
          data: _table,
        ),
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
            key: const ValueKey('audit-search'),
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: (q) => _filter(() => _q = q.trim()),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search user name or email',
              prefixIcon: Icon(Icons.search_rounded, color: t.textMuted),
            ),
          ),
        ),
        SizedBox(
          width: 240,
          child: DropdownButtonFormField<String?>(
            key: const ValueKey('audit-action'),
            initialValue: _action,
            isExpanded: true,
            decoration: const InputDecoration(isDense: true),
            items: [
              const DropdownMenuItem(value: null, child: Text('All actions')),
              for (final a in auditFilterActions)
                DropdownMenuItem(value: a, child: Text(auditLook(a).label)),
            ],
            onChanged: (v) => _filter(() => _action = v),
          ),
        ),
        SegmentedButton<int>(
          key: const ValueKey('audit-days'),
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 7, label: Text('7 days')),
            ButtonSegment(value: 30, label: Text('30 days')),
            ButtonSegment(value: 90, label: Text('90 days')),
          ],
          selected: {_days},
          onSelectionChanged: (s) => _filter(() => _days = s.first),
        ),
      ],
    );
  }

  Widget _table(AuditPage page) {
    if (page.items.isEmpty) {
      return const Panel(
        child: EmptyState(
          message: 'Nothing matches these filters yet.',
          icon: Icons.history_rounded,
        ),
      );
    }
    final from = _page * auditPerPage + 1;
    final to = from + page.items.length - 1;
    return Panel(
      title: '${page.total} action(s)',
      icon: Icons.history_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WideTable(
            columns: const [
              'Time',
              'User',
              'Role',
              'Action',
              'Target',
              'Details',
            ],
            rows: [for (final a in page.items) _row(a)],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '$from–$to of ${page.total}',
                key: const ValueKey('audit-pager-text'),
                style: TextStyle(color: context.tokens.textMuted, fontSize: 13),
              ),
              const SizedBox(width: 8),
              IconButton(
                key: const ValueKey('audit-prev'),
                tooltip: 'Newer',
                onPressed: _page > 0 ? () => setState(() => _page--) : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                key: const ValueKey('audit-next'),
                tooltip: 'Older',
                onPressed: to < page.total
                    ? () => setState(() => _page++)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  DataRow _row(AuditItem a) {
    final t = context.tokens;
    final look = auditLook(a.action);
    final details = auditDetails(a);
    return DataRow(
      key: ValueKey('audit-${a.id}'),
      cells: [
        DataCell(
          Tooltip(
            message: agoText(a.createdAt),
            child: Text(dayTimeText(a.createdAt)),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InitialsAvatar(name: a.userName ?? '', email: a.userEmail),
              const SizedBox(width: 10),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.who,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if ((a.userEmail ?? '').isNotEmpty &&
                      (a.userName ?? '').isNotEmpty)
                    Text(
                      a.userEmail!,
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                ],
              ),
            ],
          ),
        ),
        DataCell(Text(roleLabel(a.userRole))),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(look.icon, size: 16, color: t.tone(look.tone).$1),
              const SizedBox(width: 6),
              Pill(look.label, tone: look.tone),
            ],
          ),
        ),
        DataCell(Text(a.target ?? '—')),
        DataCell(
          Text(
            details.isEmpty ? '—' : details,
            style: TextStyle(color: t.textMuted),
          ),
        ),
      ],
    );
  }
}

/// The audit lines as CSV (time in local time, ISO-like).
String auditCsv(List<AuditItem> items) {
  String cell(String? v) {
    final s = (v ?? '').replaceAll('"', '""');
    // Spreadsheet formula injection: never start a cell with = + - @.
    final safe = s.startsWith(RegExp(r'[=+\-@]')) ? "'$s" : s;
    return '"$safe"';
  }

  final f = DateFormat('yyyy-MM-dd HH:mm:ss');
  final rows = [
    ['Time', 'User', 'Email', 'Role', 'Action', 'Target', 'Details'],
    for (final a in items)
      [
        f.format(a.createdAt),
        a.userName,
        a.userEmail,
        roleLabel(a.userRole),
        auditLook(a.action).label,
        a.target,
        auditDetails(a),
      ],
  ];
  return '${rows.map((r) => r.map(cell).join(',')).join('\r\n')}\r\n';
}

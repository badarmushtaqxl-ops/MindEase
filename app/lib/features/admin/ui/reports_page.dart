import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';

const _reasonText = {
  'unkind': 'Unkind',
  'harmful': 'Harmful',
  'spam': 'Spam',
  'private_info': 'Private info',
  'other': 'Other',
};

/// Reported community posts and replies (kept while the community is
/// hidden). Shows the alias and the public text — never who wrote or
/// reported it. Hide removes it; restore publishes it again.
class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String _status = 'open';

  void _reload() {
    ref.invalidate(reportsProvider('open'));
    ref.invalidate(reportsProvider('closed'));
    ref.invalidate(adminCountsProvider);
  }

  Future<void> _moderate(ReportedItem item, String action) async {
    final hide = action == 'hide';
    final ok = await confirmAction(
      context,
      title: hide ? 'Hide this ${item.kind}?' : 'Restore this ${item.kind}?',
      message: hide
          ? 'It is removed from the community and its reports are closed.'
          : 'It is published again and its reports are closed.',
      confirm: hide ? 'Hide' : 'Restore',
      danger: hide,
    );
    if (!ok || !mounted) return;
    await runAction(
      context,
      () => ref.read(adminApiProvider).moderate(item, action),
      done: hide ? 'Hidden.' : 'Restored.',
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(reportsProvider(_status));
    return AdminPage(
      title: 'Reported posts',
      subtitle: 'Community posts and replies that students reported',
      actions: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'open',
              label: Text('Open', key: ValueKey('reports-open')),
            ),
            ButtonSegment(
              value: 'closed',
              label: Text('Closed', key: ValueKey('reports-closed')),
            ),
          ],
          selected: {_status},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _status = s.first),
        ),
        RefreshButton(onPressed: _reload),
      ],
      children: [
        const PrivacyNote(
          text:
              'The community is hidden in the app for now; reports are kept '
              'here. Authors and reporters are never shown.',
        ),
        const SizedBox(height: 20),
        data.when(
          loading: () => const SizedBox(height: 240, child: LoadingView()),
          error: (e, _) => ErrorView(error: e, onRetry: _reload),
          data: (list) => list.isEmpty
              ? Panel(
                  child: EmptyView(
                    message: _status == 'open'
                        ? 'No open reports.'
                        : 'No closed reports yet.',
                    icon: Icons.verified_outlined,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final r in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ReportCard(
                          item: r,
                          onHide: () => _moderate(r, 'hide'),
                          onRestore: () => _moderate(r, 'restore'),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.item,
    required this.onHide,
    required this.onRestore,
  });

  final ReportedItem item;
  final VoidCallback onHide;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    return Panel(
      key: ValueKey('report-${item.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Pill(
                item.kind == 'post' ? 'Post' : 'Reply',
                color: AppColors.blue,
              ),
              Text(
                item.alias,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Pill.status(item.status),
              Text(
                '${item.reportCount} report(s) · last ${dayTimeText(item.lastReportedAt)}',
                style: const TextStyle(color: AppColors.textMid, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(item.text),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in item.reasons.entries)
                Pill(
                  '${_reasonText[e.key] ?? humanize(e.key)} × ${e.value}',
                  color: AppColors.redText,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              if (item.status != 'removed')
                FilledButton.icon(
                  key: ValueKey('report-hide-${item.id}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.redText,
                  ),
                  onPressed: onHide,
                  icon: const Icon(Icons.visibility_off_outlined, size: 18),
                  label: const Text('Hide'),
                ),
              if (item.status != 'published')
                OutlinedButton.icon(
                  key: ValueKey('report-restore-${item.id}'),
                  onPressed: onRestore,
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: const Text('Restore'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

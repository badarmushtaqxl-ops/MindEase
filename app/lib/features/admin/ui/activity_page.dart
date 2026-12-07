import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/admin_providers.dart';
import 'admin_widgets.dart';

/// What happened, newest first (admin and counsellor actions are named;
/// students stay unnamed). Never the content of a diary, chat or note.
class ActivityPage extends ConsumerWidget {
  const ActivityPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(activityLogProvider);
    return AdminPage(
      subtitle: 'The last 100 actions in MindEase',
      actions: [
        RefreshButton(onPressed: () => ref.invalidate(activityLogProvider)),
      ],
      children: [
        data.when(
          loading: () => const TableSkeleton(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(activityLogProvider),
          ),
          data: (list) => list.isEmpty
              ? const Panel(
                  child: EmptyState(
                    message: 'Nothing has happened yet.',
                    icon: Icons.history,
                  ),
                )
              : Panel(
                  child: WideTable(
                    columns: const ['When', 'Who', 'Action', 'Area', 'On'],
                    rows: [
                      for (final a in list)
                        DataRow(
                          key: ValueKey('activity-${a.id}'),
                          cells: [
                            DataCell(Text(dayTimeText(a.createdAt))),
                            DataCell(
                              Text(
                                a.actorName == null
                                    ? humanize(a.actorRole)
                                    : '${a.actorName} (${a.actorRole})',
                              ),
                            ),
                            DataCell(Text(humanize(a.action))),
                            DataCell(
                              Pill(humanize(a.category), tone: Tone.info),
                            ),
                            DataCell(Text(humanize(a.targetKind ?? '—'))),
                          ],
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

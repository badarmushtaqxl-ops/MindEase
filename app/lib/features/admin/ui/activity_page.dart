import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';

/// What happened, newest first: the latest 10, then "Show more" (10 at a
/// time). Admin and counsellor actions are named; students stay unnamed, and
/// a student account in the "On" column shows only a masked email. Never the
/// content of a diary, chat or note.
class ActivityPage extends ConsumerStatefulWidget {
  const ActivityPage({super.key});

  static const step = 10;

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage> {
  int _limit = ActivityPage.step;

  /// Kept on screen while "Show more" loads.
  List<ActivityItem>? _last;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(activityLogProvider(_limit));
    final list = data.value ?? (data.isLoading ? _last : null);
    if (data.value != null) _last = data.value;
    return AdminPage(
      subtitle: 'The latest actions in MindEase, newest first',
      actions: [
        RefreshButton(
          onPressed: () => ref.invalidate(activityLogProvider(_limit)),
        ),
      ],
      children: [
        if (list == null && data.hasError)
          ErrorState(
            error: data.error!,
            onRetry: () => ref.invalidate(activityLogProvider(_limit)),
          )
        else if (list == null)
          const TableSkeleton()
        else if (list.isEmpty)
          const Panel(
            child: EmptyState(
              message: 'Nothing has happened yet.',
              icon: Icons.history,
            ),
          )
        else
          Panel(
            icon: Icons.history_rounded,
            title: 'Showing the latest ${list.length}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WideTable(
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
                          DataCell(Pill(humanize(a.category), tone: Tone.info)),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: Text(
                                a.targetName ?? humanize(a.targetText),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: a.targetName == null
                                      ? context.tokens.textSubtle
                                      : context.tokens.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (list.length >= _limit) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: OutlinedButton.icon(
                      key: const ValueKey('activity-more'),
                      onPressed: data.isLoading
                          ? null
                          : () => setState(() => _limit += ActivityPage.step),
                      icon: const Icon(Icons.expand_more_rounded, size: 18),
                      label: const Text('Show more'),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

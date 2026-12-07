import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';

const _statuses = [
  'pending',
  'confirmed',
  'completed',
  'rejected',
  'cancelled',
];

/// Appointments monitor: how many in each state, and the list with time,
/// counsellor, type and status — no student name, no notes, no results.
class AppointmentsPage extends ConsumerStatefulWidget {
  const AppointmentsPage({super.key});

  @override
  ConsumerState<AppointmentsPage> createState() => _AppointmentsPageState();
}

class _AppointmentsPageState extends ConsumerState<AppointmentsPage> {
  String? _status;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(adminAppointmentsProvider);
    return AdminPage(
      subtitle: 'Bookings with counsellors, by status',
      actions: [
        RefreshButton(
          onPressed: () => ref.invalidate(adminAppointmentsProvider),
        ),
      ],
      children: [
        const PrivacyNote(
          text:
              'Student names, session notes and results are never shown '
              'here — only the time, the counsellor, the type and the status.',
        ),
        const SizedBox(height: AdminTokens.gap),
        data.when(
          loading: () => const TableSkeleton(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(adminAppointmentsProvider),
          ),
          data: (a) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ResponsiveGrid(
                minWidth: 170,
                children: [
                  KpiCard(
                    key: const ValueKey('appt-upcoming'),
                    label: 'Upcoming',
                    value: '${a.counts['upcoming']}',
                    icon: Icons.event_available_outlined,
                    tone: Tone.info,
                  ),
                  for (final s in _statuses)
                    KpiCard(
                      key: ValueKey('appt-$s'),
                      label: humanize(s),
                      value: '${a.counts[s]}',
                      icon: switch (s) {
                        'pending' => Icons.hourglass_top_rounded,
                        'confirmed' => Icons.check_circle_outline,
                        'completed' => Icons.task_alt_rounded,
                        'rejected' => Icons.block_outlined,
                        _ => Icons.cancel_outlined,
                      },
                      tone: switch (s) {
                        'pending' => Tone.warning,
                        'confirmed' || 'completed' => Tone.success,
                        'rejected' => Tone.danger,
                        _ => Tone.neutral,
                      },
                    ),
                  KpiCard(
                    key: const ValueKey('appt-unpaid'),
                    label: 'Waiting for payment',
                    value: '${a.counts['unpaid']}',
                    icon: Icons.payments_outlined,
                    tone: Tone.danger,
                  ),
                ],
              ),
              const SizedBox(height: AdminTokens.gap),
              _list(a.items),
            ],
          ),
        ),
      ],
    );
  }

  Widget _list(List<AdminAppointment> all) {
    final list = _status == null
        ? all
        : all.where((x) => x.status == _status).toList();
    return Panel(
      title: 'All appointments',
      icon: Icons.event_note_outlined,
      trailing: Wrap(
        spacing: 6,
        children: [
          ChoiceChip(
            key: const ValueKey('appt-filter-all'),
            label: const Text('All'),
            selected: _status == null,
            onSelected: (_) => setState(() => _status = null),
          ),
          for (final s in _statuses)
            ChoiceChip(
              key: ValueKey('appt-filter-$s'),
              label: Text(humanize(s)),
              selected: _status == s,
              onSelected: (_) => setState(() => _status = s),
            ),
        ],
      ),
      child: list.isEmpty
          ? const EmptyState(
              message: 'No appointments here.',
              icon: Icons.event_busy_outlined,
            )
          : WideTable(
              columns: const ['When', 'Counsellor', 'Type', 'Status'],
              rows: [
                for (final x in list)
                  DataRow(
                    key: ValueKey('appt-row-${x.id}'),
                    cells: [
                      DataCell(Text(dayTimeText(x.startsAt))),
                      DataCell(Text(x.counselorName ?? '—')),
                      DataCell(Text(humanize(x.sessionType))),
                      DataCell(Pill.status(x.status)),
                    ],
                  ),
              ],
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/date_text.dart';
import '../../../core/links.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../data/appointments_api.dart';
import '../state/appointments_providers.dart';
import 'appointment_widgets.dart';
import '../../../core/network/network_banner.dart';

/// The Care tab (Umayya's care tab + appointment cards): my sessions, then
/// the verified counselors with "Book".
class CareTab extends ConsumerWidget {
  const CareTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine = ref.watch(myAppointmentsProvider);
    final counselors = ref.watch(counselorsProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(myAppointmentsProvider);
        ref.invalidate(counselorsProvider);
      },
      child: ListView(
        padding: AppTheme.pagePadding,
        children: [
          SectionLabel(l10n.careMySessions),
          mine.when(
            loading: () => const SizedBox(height: 80, child: LoadingView()),
            error: (e, _) => ErrorView(
              error: e,
              onRetry: () => ref.invalidate(myAppointmentsProvider),
            ),
            data: (list) {
              final open = list.where((a) => a.isOpen).toList()
                ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
              if (open.isEmpty) {
                return Text(
                  l10n.careNoSessions,
                  key: const ValueKey('care-no-sessions'),
                  style: const TextStyle(color: AppColors.textMid),
                );
              }
              return Column(
                children: [
                  for (final a in open)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _AppointmentCard(appt: a),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          SectionLabel(l10n.careCounselors),
          counselors.when(
            loading: () => const SizedBox(height: 80, child: LoadingView()),
            error: (e, _) => ErrorView(
              error: e,
              onRetry: () => ref.invalidate(counselorsProvider),
            ),
            data: (list) => list.isEmpty
                ? Text(
                    l10n.careNoCounselors,
                    style: const TextStyle(color: AppColors.textMid),
                  )
                : Column(
                    children: [
                      for (final c in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: CounselorCard(
                            counselor: c,
                            onBook: () =>
                                context.push(AppPaths.book(counselorId: c.id)),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.carePrivacy,
            style: const TextStyle(fontSize: 12, color: AppColors.textMid),
          ),
        ],
      ),
    );
  }
}

class CounselorCard extends StatelessWidget {
  const CounselorCard({
    super.key,
    required this.counselor,
    this.onBook,
    this.selected = false,
    this.onTap,
  });

  final Counselor counselor;
  final VoidCallback? onBook;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = counselor;
    return AppCard(
      key: ValueKey('counselor-${c.id}'),
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  c.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Pill(feeLabel(l10n, c.feePkr)),
            ],
          ),
          if (c.title.isNotEmpty || c.specialization.isNotEmpty)
            Text(
              [
                c.title,
                c.specialization,
              ].where((s) => s.isNotEmpty).join(' · '),
              style: const TextStyle(fontSize: 13, color: AppColors.textMid),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              for (final t in c.sessionTypes)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(sessionIcon(t), size: 16, color: AppColors.teal),
                    const SizedBox(width: 4),
                    Text(
                      sessionLabel(l10n, t),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
            ],
          ),
          if (onBook != null) ...[
            const SizedBox(height: 12),
            FilledButton(
              key: ValueKey('book-${c.id}'),
              onPressed: onBook,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
              child: Text(l10n.careBook),
            ),
          ],
        ],
      ),
    );
  }
}

class _AppointmentCard extends ConsumerWidget {
  const _AppointmentCard({required this.appt});

  final Appointment appt;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.apptCancelTitle),
        content: Text(l10n.apptCancelBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.apptKeep),
          ),
          TextButton(
            key: const ValueKey('appt-cancel-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.apptCancel),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(appointmentsApiProvider).cancel(appt.id);
      ref.invalidate(myAppointmentsProvider);
    } on ApiException catch (e) {
      if (context.mounted) {
        showAppSnack(
          context,
          apiErrorText(AppLocalizations.of(context), e),
          kind: SnackKind.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final link = appt.meetingLink;
    return AppCard(
      key: ValueKey('appt-${appt.id}'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(sessionIcon(appt.sessionType), color: AppColors.teal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appt.counselorName ?? l10n.careCounselor,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Pill(
                statusLabel(l10n, appt.status),
                color: statusColor(appt.status),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${dateTimeText(context, appt.startsAt)} · '
            '${sessionLabel(l10n, appt.sessionType)}',
            style: const TextStyle(fontSize: 13, color: AppColors.textMid),
          ),
          if (appt.feePkr > 0 && appt.paymentStatus != 'paid')
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.apptPaymentLater(appt.feePkr),
                style: const TextStyle(fontSize: 12, color: AppColors.redText),
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              if (appt.status == 'confirmed' && link != null)
                OutlinedButton.icon(
                  key: ValueKey('appt-join-${appt.id}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  onPressed: () => ref.read(linkOpenerProvider)(link),
                  icon: const Icon(Icons.video_call_outlined),
                  label: Text(l10n.apptJoin),
                ),
              TextButton(
                key: ValueKey('appt-cancel-${appt.id}'),
                onPressed: () => _cancel(context, ref),
                child: Text(l10n.apptCancel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

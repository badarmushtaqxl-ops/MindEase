import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/links.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../data/counselor_api.dart';
import '../state/counselor_providers.dart';
import 'counselor_widgets.dart';
import 'session_actions.dart';

/// All bookings: requests, upcoming (with the meeting link), finished ones
/// to mark completed, and earlier ones.
class CounselorSessionsTab extends ConsumerWidget {
  const CounselorSessionsTab({super.key, this.clock = DateTime.now});

  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(sessionsProvider)
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: SkeletonList(count: 3),
          ),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(sessionsProvider),
          ),
          data: (all) {
            final g = SessionGroups(all, clock());
            return RefreshIndicator(
              onRefresh: () => ref.refresh(sessionsProvider.future),
              child: ListView(
                padding: AppTheme.pagePadding,
                children: [
                  if (g.pending.isNotEmpty) ...[
                    SectionLabel(l10n.cRequests),
                    for (final s in g.pending)
                      SessionCard(
                        session: s,
                        actions: RequestButtons(session: s),
                      ),
                    const SizedBox(height: 8),
                  ],
                  SectionLabel(l10n.cUpcoming),
                  if (g.upcoming.isEmpty) EmptyBox(l10n.cNoUpcoming),
                  for (final s in g.upcoming)
                    SessionCard(
                      session: s,
                      actions: s.meetingLink == null
                          ? null
                          : _JoinButton(session: s),
                    ),
                  if (g.toComplete.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SectionLabel(l10n.cToComplete),
                    for (final s in g.toComplete)
                      SessionCard(
                        session: s,
                        actions: CompleteButton(session: s),
                      ),
                  ],
                  const SizedBox(height: 8),
                  SectionLabel(l10n.cPast),
                  if (g.past.isEmpty) EmptyBox(l10n.cNoPast),
                  for (final s in g.past) SessionCard(session: s),
                ],
              ),
            );
          },
        );
  }
}

class _JoinButton extends ConsumerWidget {
  const _JoinButton({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        key: ValueKey('join-${session.id}'),
        onPressed: () async {
          final ok = await ref.read(linkOpenerProvider)(session.meetingLink!);
          if (!ok && context.mounted) {
            showAppSnack(context, l10n.commonError, kind: SnackKind.error);
          }
        },
        icon: const Icon(Icons.open_in_new_rounded),
        label: Text(l10n.apptJoin),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../state/counselor_providers.dart';
import 'counselor_widgets.dart';
import 'session_actions.dart';

/// Counselor Home: Today · Requests · Sharing, the requests to answer, and
/// the next sessions (Umayya's counsellor_dashboard.dart Home tab).
class CounselorHomeTab extends ConsumerWidget {
  const CounselorHomeTab({super.key, this.clock = DateTime.now});

  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sessions = ref.watch(sessionsProvider);
    final sharing = ref.watch(sharedStudentsProvider).value?.length;
    return sessions.when(
      loading: () => LoadingView(message: l10n.commonLoading),
      error: (e, _) =>
          ErrorView(error: e, onRetry: () => ref.invalidate(sessionsProvider)),
      data: (all) {
        final g = SessionGroups(all, clock());
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(sharedStudentsProvider);
            return ref.refresh(sessionsProvider.future);
          },
          child: ListView(
            padding: AppTheme.pagePadding,
            children: [
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      key: const ValueKey('stat-today'),
                      icon: Icons.calendar_today_outlined,
                      value: '${g.todayCount}',
                      label: l10n.cStatToday,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      key: const ValueKey('stat-requests'),
                      icon: Icons.access_time_outlined,
                      value: '${g.pending.length}',
                      label: l10n.cStatRequests,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      key: const ValueKey('stat-sharing'),
                      icon: Icons.people_alt_outlined,
                      value: sharing == null ? '–' : '$sharing',
                      label: l10n.cStatSharing,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SectionLabel(l10n.cRequests),
              if (g.pending.isEmpty) EmptyBox(l10n.cNoRequests),
              for (final s in g.pending)
                SessionCard(
                  session: s,
                  actions: RequestButtons(session: s),
                ),
              const SizedBox(height: 8),
              SectionLabel(l10n.cUpcoming),
              if (g.upcoming.isEmpty) EmptyBox(l10n.cNoUpcoming),
              for (final s in g.upcoming.take(3)) SessionCard(session: s),
            ],
          ),
        );
      },
    );
  }
}

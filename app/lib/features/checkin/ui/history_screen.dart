import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/date_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/state_views.dart';
import '../checkin_routes.dart';
import '../state/checkin_controller.dart';
import 'result_placeholder_screen.dart';
import '../../../core/widgets/level_badge.dart';

/// "My past check-ins": every finished attempt (date, time, Q, level), newest
/// first. The latest attempt of each day is marked — it is the one that counts.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = ref.watch(checkinHistoryProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkinHistory)),
      body: items.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: SkeletonList(count: 4, height: 72),
        ),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(checkinHistoryProvider),
        ),
        data: (list) => list.isEmpty
            ? EmptyView(
                key: const ValueKey('history-empty'),
                icon: Icons.history_rounded,
                message: l10n.checkinHistoryEmpty,
                action: OutlinedButton(
                  onPressed: () => context.go(CheckinRoutes.start),
                  child: Text(l10n.checkinHistoryStart),
                ),
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(checkinHistoryProvider.future),
                child: ListView(
                  padding: AppTheme.pagePadding,
                  children: [
                    for (final h in list)
                      Padding(
                        key: ValueKey('history-${h.assessmentId}'),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusCard,
                          ),
                          onTap: () => context.push(
                            CheckinRoutes.result(h.assessmentId),
                          ),
                          child: AppCard(
                            selected: h.countsForDay,
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        dateTimeText(context, h.submittedAt),
                                        style: text.titleSmall,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${l10n.checkinAttempt(h.attempt)} · '
                                        'Q ${ResultPlaceholderScreen.formatScore(h.qScore)}',
                                        style: text.bodyMedium,
                                      ),
                                      if (h.countsForDay) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          l10n.checkinCountsForDay,
                                          style: text.bodySmall?.copyWith(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                LevelBadge(level: h.level),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/date_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../state/habits_providers.dart';
import 'habit_widgets.dart';

/// The Habits tab: today, the last 7 days as small charts, and the list.
/// [trend]: the stress trend chart card (from the trends feature, given by
/// the home shell so this feature does not depend on it).
class HabitsTab extends ConsumerWidget {
  const HabitsTab({super.key, this.trend});

  final Widget? trend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final recent = ref.watch(recentHabitsProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(recentHabitsProvider),
      child: ListView(
        padding: AppTheme.pagePadding,
        children: [
          const TodayHabitsCard(),
          const SizedBox(height: 16),
          SectionLabel(l10n.habitsLast7),
          recent.when(
            loading: () => const SizedBox(height: 100, child: LoadingView()),
            error: (e, _) => ErrorView(
              error: e,
              onRetry: () => ref.invalidate(recentHabitsProvider),
            ),
            data: (days) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HabitWeekCharts(days: days),
                const SizedBox(height: 12),
                for (final d in days)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateText(context, d.date),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            [
                              '${l10n.habitsSleepShort}: '
                                  '${d.sleepHours == null ? l10n.habitsSkipped : l10n.habitsHoursShort(d.sleepHours!.toStringAsFixed(1))}',
                              '${l10n.habitsScreenShort}: '
                                  '${d.screenHours == null ? l10n.habitsSkipped : l10n.habitsHoursShort(d.screenHours!.toStringAsFixed(1))}',
                              '${l10n.habitsStepsShort}: '
                                  '${d.steps ?? l10n.habitsSkipped}',
                            ].join(' · '),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMid,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (days.isEmpty)
                  Text(
                    l10n.habitsNoneYet,
                    style: const TextStyle(color: AppColors.textMid),
                  ),
              ],
            ),
          ),
          if (trend != null) ...[const SizedBox(height: 16), trend!],
        ],
      ),
    );
  }
}

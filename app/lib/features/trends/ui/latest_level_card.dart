import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/stress_gauge.dart';
import '../data/trends_api.dart';

/// "YOUR STRESS LEVEL" on Home: the latest saved result (last 30 days), with
/// "Why?" opening it exactly as it was saved (rule 19).
class LatestLevelCard extends ConsumerWidget {
  const LatestLevelCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final trends = ref.watch(trendsProvider(30));
    final latest = trends.value?.points.lastOrNull;
    return AppCard(
      key: const ValueKey('latest-level'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(
            l10n.homeYourLevel,
            action: latest == null
                ? null
                : TextButton(
                    key: const ValueKey('latest-why'),
                    onPressed: () =>
                        context.push(AppPaths.savedResult(latest.resultId)),
                    child: Text(l10n.homeWhy),
                  ),
          ),
          trends.when(
            loading: () => const SizedBox(height: 120, child: LoadingView()),
            error: (e, _) => ErrorView(
              error: e,
              onRetry: () => ref.invalidate(trendsProvider(30)),
            ),
            data: (_) => latest == null
                ? Text(
                    l10n.homeNoResult,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMid),
                  )
                : Column(
                    children: [
                      StressGauge(
                        score: latest.score,
                        level: latest.level,
                        outOfLabel: l10n.resultOutOf100,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.homeLevelFrom(
                          MaterialLocalizations.of(context)
                              .formatMediumDate(latest.date),
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMid,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

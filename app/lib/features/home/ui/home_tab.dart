import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/primary_button.dart';
import '../../habits/habits.dart';
import '../../trends/trends.dart';

/// The Home tab (Umayya's home tab): today's check-in, the latest level, the
/// 7 / 30-day trend, today's habits and the ways to get support.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(trendsProvider);
      },
      child: ListView(
        padding: AppTheme.pagePadding,
        children: [
          AppCard(
            key: const ValueKey('home-checkin'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.homeCheckinTitle, style: text.titleLarge),
                const SizedBox(height: 6),
                Text(
                  l10n.homeCheckinBody,
                  style: text.bodyMedium?.copyWith(color: AppColors.textMid),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  key: const ValueKey('home-start-checkin'),
                  label: l10n.homeStartCheckin,
                  onPressed: () => context.push(AppPaths.checkin),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const LatestLevelCard(),
          const SizedBox(height: 14),
          const TrendChartCard(),
          const SizedBox(height: 14),
          const TodayHabitsCard(),
          const SizedBox(height: 14),
          _ActionTile(
            keyName: 'home-diary',
            icon: Icons.auto_stories_outlined,
            title: l10n.homeDiary,
            subtitle: l10n.homeDiarySub,
            onTap: () => context.push(AppPaths.diary),
          ),
          _ActionTile(
            keyName: 'home-chat',
            icon: Icons.chat_bubble_outline_rounded,
            title: l10n.homeChat,
            subtitle: l10n.homeChatSub,
            onTap: () => context.push(AppPaths.chat),
          ),
          _ActionTile(
            keyName: 'home-breathing',
            icon: Icons.air_rounded,
            title: l10n.homeBreathing,
            subtitle: l10n.homeBreathingSub,
            onTap: () => context.push(AppPaths.breathing),
          ),
          _ActionTile(
            keyName: 'home-care',
            icon: Icons.volunteer_activism_outlined,
            title: l10n.homeCare,
            subtitle: l10n.homeCareSub,
            onTap: () => context.go(AppPaths.care),
          ),
          if (AppConfig.featureCommunity)
            _ActionTile(
              keyName: 'home-community',
              icon: Icons.forum_outlined,
              title: l10n.homeCommunity,
              subtitle: l10n.homeCommunitySub,
              onTap: () => context.push(AppPaths.community),
            ),
          const SizedBox(height: 8),
          NotDiagnosisNote(text: l10n.notDiagnosis),
          if (AppConfig.devFakeLogin) ...[
            const SizedBox(height: 16),
            const DevToolsCard(),
          ],
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.keyName,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String keyName;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        key: ValueKey(keyName),
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.bgGreen,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.teal, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMid,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.adaptive.arrow_forward_rounded, color: AppColors.teal),
          ],
        ),
      ),
    );
  }
}

/// DEV ONLY (shown only when DEV_FAKE_LOGIN is on, never in a release build):
/// says the fake login is active and resets today's check-in for re-testing.
/// The backend route exists only with a local dev database. Not translated:
/// developers only.
class DevToolsCard extends ConsumerStatefulWidget {
  const DevToolsCard({super.key});

  @override
  ConsumerState<DevToolsCard> createState() => _DevToolsCardState();
}

class _DevToolsCardState extends ConsumerState<DevToolsCard> {
  bool _busy = false;

  Future<void> _reset() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final r = await ref
          .read(apiClientProvider)
          .post('/api/v1/dev/reset-today');
      final deleted = (r as Map)['deleted'];
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            deleted == 0
                ? 'No check-in today — nothing to reset.'
                : "Today's check-in was reset.",
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Reset failed: ${e is ApiException ? e.message : e}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      color: AppColors.adminBg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.build_circle_outlined, color: AppColors.adminFg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'DEV MODE — fake student login',
                  style: text.titleSmall?.copyWith(color: AppColors.adminFg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('dev-reset-today'),
            onPressed: _busy ? null : _reset,
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text("Reset today's check-in"),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api/api_client.dart';
import '../core/config/app_config.dart';
import '../core/providers.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/primary_button.dart';
import '../core/widgets/state_views.dart';
import '../core/routing/app_paths.dart';
import '../features/checkin/checkin_routes.dart';

/// GET /api/v1/me — proves login + backend JWT check + database work end to end.
final _meProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final data = await ref.watch(apiClientProvider).get('/api/v1/me');
  return Map<String, dynamic>.from(data as Map);
});

/// TEMPORARY home for the host app. Umayya's Home replaces it; her
/// "Start check-in" button goes to [CheckinRoutes.start].
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(_meProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MindEase'),
        actions: [
          if (!AppConfig.devFakeLogin)
            IconButton(
              tooltip: 'Log out',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => ref.read(authServiceProvider).signOut(),
            ),
        ],
      ),
      body: me.when(
        loading: () => const LoadingView(message: 'Connecting to MindEase…'),
        error: (e, _) =>
            ErrorView(error: e, onRetry: () => ref.invalidate(_meProvider)),
        data: (user) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Welcome back', style: text.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Signed in as ${user['role']}',
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Daily check-in', style: text.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    '10 short questions, an optional diary and your habits. '
                    'About 3 minutes.',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: 'Start check-in',
                    onPressed: user['role'] == 'student'
                        ? () => context.push(CheckinRoutes.start)
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Talk it through', style: text.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Chat with the MindEase assistant (AI). Not a diagnosis.',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    key: const ValueKey('home-chat'),
                    label: 'Open chat',
                    onPressed: user['role'] == 'student'
                        ? () => context.push(AppPaths.chat)
                        : null,
                  ),
                  if (AppConfig.featureCommunity) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const ValueKey('home-community'),
                      onPressed: user['role'] == 'student'
                          ? () => context.push(AppPaths.community)
                          : null,
                      icon: const Icon(Icons.forum_outlined),
                      label: const Text('Community'),
                    ),
                  ],
                ],
              ),
            ),
            if (AppConfig.devFakeLogin) ...[
              const SizedBox(height: 20),
              const DevToolsCard(),
            ],
          ],
        ),
      ),
    );
  }
}

/// DEV ONLY (shown only when DEV_FAKE_LOGIN is on, never in a release build):
/// says the fake login is active and resets today's check-in for re-testing.
/// The backend route exists only with a local dev database.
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

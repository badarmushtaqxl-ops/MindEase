import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/providers.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/primary_button.dart';
import '../core/widgets/state_views.dart';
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
          if (AppConfig.devFakeLogin)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Chip(label: Text('DEV LOGIN')),
            )
          else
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
          ],
        ),
      ),
    );
  }
}

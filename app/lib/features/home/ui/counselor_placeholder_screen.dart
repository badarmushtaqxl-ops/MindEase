import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/mindease_header.dart';
import '../../../core/widgets/state_views.dart';

/// The counselor portal is ported next (Umayya's counsellor_dashboard.dart,
/// Phase 5). Until then a counselor who logs in lands here and can log out.
class CounselorPlaceholderScreen extends ConsumerWidget {
  const CounselorPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Column(
        children: [
          MindEaseHeader(
            title: l10n.counselorPortalTitle,
            subtitle: l10n.counselorPortalSub,
          ),
          Expanded(
            child: EmptyView(
              message: l10n.counselorPortalSoon,
              icon: Icons.volunteer_activism_outlined,
              action: OutlinedButton.icon(
                key: const ValueKey('counselor-logout'),
                onPressed: () => ref.read(authGatewayProvider).signOut(),
                icon: const Icon(Icons.logout_rounded),
                label: Text(l10n.profileLogout),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

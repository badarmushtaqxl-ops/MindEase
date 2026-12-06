import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_label.dart';
import '../data/counselor_api.dart';
import '../state/counselor_providers.dart';
import 'counselor_widgets.dart';
import 'profile_tab.dart' show confirmLogout;

/// A counselor the admin has not verified yet (rule 11): no portal, no
/// students, no bookings. They can check again or log out.
class WaitingForApprovalView extends ConsumerWidget {
  const WaitingForApprovalView({super.key, this.profile});

  final CounselorProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = profile;
    return ListView(
      key: const ValueKey('counselor-waiting'),
      padding: AppTheme.pagePadding,
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: AppColors.counselorBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.hourglass_top_rounded,
              size: 40,
              color: AppColors.counselorFg,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.cWaitingTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.cWaitingBody,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMid),
        ),
        if (p != null) ...[
          const SizedBox(height: 18),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionLabel(l10n.cWaitingYourDetails),
                Text(
                  p.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                FeeBadge(feePkr: p.feePkr),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const ValueKey('waiting-check'),
          onPressed: () => ref.invalidate(portalAccessProvider),
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.cWaitingCheck),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const ValueKey('counselor-logout'),
          onPressed: () => confirmLogout(context, ref),
          icon: const Icon(Icons.logout_rounded),
          label: Text(l10n.profileLogout),
        ),
      ],
    );
  }
}

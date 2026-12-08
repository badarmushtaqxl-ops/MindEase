import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/date_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/state_views.dart';
import '../counselor_paths.dart';
import '../state/counselor_providers.dart';

/// Students who share their records with me NOW (consent active, rule 13).
/// Withdrawing consent removes a student at once: the list is the backend's.
class CounselorStudentsTab extends ConsumerWidget {
  const CounselorStudentsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final help = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, color: AppColors.green, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l10n.cSharedHelp,
              key: const ValueKey('students-help'),
              style: const TextStyle(fontSize: 13, color: AppColors.textMid),
            ),
          ),
        ],
      ),
    );
    return ref
        .watch(sharedStudentsProvider)
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: SkeletonList(count: 3, height: 72),
          ),
          error: (e, _) => ErrorView(
            error: e,
            onRetry: () => ref.invalidate(sharedStudentsProvider),
          ),
          data: (list) => RefreshIndicator(
            onRefresh: () => ref.refresh(sharedStudentsProvider.future),
            child: ListView(
              padding: AppTheme.pagePadding,
              children: [
                help,
                if (list.isEmpty)
                  EmptyView(
                    message: l10n.cNoStudents,
                    icon: Icons.people_outline_rounded,
                  ),
                for (final s in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      key: ValueKey('student-${s.id}'),
                      padding: const EdgeInsets.all(14),
                      onTap: () => context.push(CounselorPaths.student(s.id)),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppColors.bgGreen,
                            child: Icon(
                              Icons.person_outline,
                              color: AppColors.teal,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  l10n.cSharingSince(
                                    dateText(context, s.sharingSince),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMid,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.adaptive.arrow_forward_rounded,
                            color: AppColors.teal,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
  }
}

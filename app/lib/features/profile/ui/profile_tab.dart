import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/section_label.dart';

/// The Profile tab (Umayya's "Student Profile & Privacy"): account, app
/// language, sharing per counselor, past check-ins, log out.
/// [consents]: the M9 consent list (given by the home shell).
class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key, this.consents});

  final Widget? consents;

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.profileLogout),
        content: Text(l10n.profileLogoutAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.consentNo),
          ),
          TextButton(
            key: const ValueKey('logout-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.profileLogout),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authGatewayProvider).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current =
        ref.watch(appLanguageProvider) ??
        AppLanguage.of(Localizations.localeOf(context));
    final email = ref.watch(authGatewayProvider).email;
    final labels = {
      AppLanguage.en: 'English',
      AppLanguage.ur: 'اردو',
      AppLanguage.urLatn: 'Roman Urdu',
    };
    return ListView(
      padding: AppTheme.pagePadding,
      children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.bgGreen,
                child: Icon(Icons.person_outline, color: AppColors.teal),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.profileStudent,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      email ?? (AppConfig.devFakeLogin ? 'DEV' : ''),
                      key: const ValueKey('profile-email'),
                      style: const TextStyle(color: AppColors.textMid),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionLabel(l10n.profileLanguage),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final lang in AppLanguage.values)
              ChoiceChip(
                key: ValueKey('lang-${lang.code}'),
                label: Text(labels[lang]!),
                selected: lang == current,
                showCheckmark: false,
                selectedColor: AppColors.teal,
                labelStyle: TextStyle(
                  color: lang == current ? Colors.white : AppColors.textDark,
                ),
                onSelected: (_) =>
                    ref.read(appLanguageProvider.notifier).set(lang),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.profileLanguageHelp,
          style: const TextStyle(fontSize: 12, color: AppColors.textMid),
        ),
        if (consents != null) ...[
          const SizedBox(height: 18),
          SectionLabel(l10n.profileSharing),
          Text(
            l10n.profileSharingHelp,
            style: const TextStyle(fontSize: 13, color: AppColors.textMid),
          ),
          const SizedBox(height: 6),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: consents!,
          ),
        ],
        const SizedBox(height: 18),
        AppCard(
          key: const ValueKey('profile-history'),
          onTap: () => context.push(AppPaths.checkinHistory),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.history_rounded, color: AppColors.teal),
              const SizedBox(width: 12),
              Expanded(child: Text(l10n.profileHistory)),
              Icon(Icons.adaptive.arrow_forward_rounded, color: AppColors.teal),
            ],
          ),
        ),
        const SizedBox(height: 16),
        NotDiagnosisNote(text: l10n.notDiagnosis),
        if (!AppConfig.devFakeLogin) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const ValueKey('logout'),
            onPressed: () => _logout(context, ref),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.redBg,
              foregroundColor: AppColors.redText,
            ),
            icon: const Icon(Icons.logout_rounded),
            label: Text(l10n.profileLogout),
          ),
        ],
      ],
    );
  }
}

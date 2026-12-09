import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/sign_out.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/change_password_form.dart';
import '../../../core/widgets/section_label.dart';
import '../data/counselor_api.dart';
import '../state/counselor_providers.dart';
import 'counselor_widgets.dart';

/// Asks first, then logs out (the router opens the auth screen).
Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(l10n.profileLogoutAsk),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cGoBack),
        ),
        TextButton(
          key: const ValueKey('logout-confirm'),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l10n.profileLogout),
        ),
      ],
    ),
  );
  if (ok == true) {
    await signOutLogged(
      ref.read(apiClientProvider),
      ref.read(authServiceProvider),
    );
  }
}

/// The counselor's card: title, fee, verified, email; app language; log out.
class CounselorProfileTab extends ConsumerWidget {
  const CounselorProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // The tabs are only shown when the portal is open (see the shell).
    final access = ref.watch(portalAccessProvider).value;
    final profile = access is PortalOpen
        ? access.profile
        : const CounselorProfile(
            title: '',
            specialization: '',
            feePkr: 0,
            verified: false,
          );
    final email = ref.watch(authServiceProvider).email;
    final current =
        ref.watch(appLanguageProvider) ??
        AppLanguage.of(Localizations.localeOf(context));
    const labels = {
      AppLanguage.en: 'English',
      AppLanguage.ur: 'اردو',
      AppLanguage.urLatn: 'Roman Urdu',
    };
    return ListView(
      padding: AppTheme.pagePadding,
      children: [
        AppCard(
          key: const ValueKey('counselor-card'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.counselorBg,
                    child: Icon(
                      Icons.volunteer_activism_outlined,
                      color: AppColors.counselorFg,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.title.isEmpty ? l10n.cAccount : profile.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          email ?? '',
                          style: const TextStyle(color: AppColors.textMid),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (profile.verified)
                    Chip(
                      avatar: const Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: AppColors.green,
                      ),
                      label: Text(l10n.cVerified),
                      backgroundColor: AppColors.bgGreen,
                      side: BorderSide.none,
                    ),
                  FeeBadge(feePkr: profile.feePkr),
                ],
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
        const SizedBox(height: 18),
        AppCard(
          key: const ValueKey('profile-change-password'),
          onTap: () =>
              showChangePasswordSheet(context, ref.read(authServiceProvider)),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.lock_reset_rounded, color: AppColors.teal),
              const SizedBox(width: 12),
              Expanded(child: Text(l10n.pwChangeTitle)),
              Icon(Icons.adaptive.arrow_forward_rounded, color: AppColors.teal),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          key: const ValueKey('logout'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.redText,
            side: const BorderSide(color: AppColors.redText),
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => confirmLogout(context, ref),
          icon: const Icon(Icons.logout_rounded),
          label: Text(l10n.profileLogout),
        ),
      ],
    );
  }
}

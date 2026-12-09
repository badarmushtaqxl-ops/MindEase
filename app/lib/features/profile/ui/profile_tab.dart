import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/sign_out.dart';
import '../../../core/drafts/draft_store.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/change_password_form.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/section_label.dart';
import '../data/profile_api.dart';
import 'edit_profile_sheet.dart';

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
    if (ok != true) return;
    // Unsent words stay on this phone only for this account.
    await ref.read(draftStoreProvider).clearAll();
    await signOutLogged(
      ref.read(apiClientProvider),
      ref.read(authServiceProvider),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current =
        ref.watch(appLanguageProvider) ??
        AppLanguage.of(Localizations.localeOf(context));
    final email = ref.watch(authServiceProvider).email;
    final labels = {
      AppLanguage.en: 'English',
      AppLanguage.ur: 'اردو',
      AppLanguage.urLatn: 'Roman Urdu',
    };
    return ListView(
      padding: AppTheme.pagePadding,
      children: [
        _AccountCard(email: email),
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
        const SizedBox(height: 10),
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
        const SizedBox(height: 16),
        NotDiagnosisNote(text: l10n.notDiagnosis),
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
    );
  }
}

/// Name, email, age and department, with "Edit profile".
class _AccountCard extends ConsumerWidget {
  const _AccountCard({required this.email});

  final String? email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider);
    final p = profile.value;
    final name = (p?.fullName ?? '').isEmpty
        ? l10n.profileStudent
        : p!.fullName;
    return AppCard(
      key: const ValueKey('profile-card'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.bgGreen,
                child: Text(
                  name.characters.first.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.teal,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      key: const ValueKey('profile-name-text'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      email ?? p?.email ?? '',
                      key: const ValueKey('profile-email'),
                      style: const TextStyle(color: AppColors.textMid),
                    ),
                  ],
                ),
              ),
              if (p != null)
                IconButton(
                  key: const ValueKey('profile-edit'),
                  tooltip: l10n.profileEdit,
                  color: AppColors.teal,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => showEditProfileSheet(context, p),
                ),
            ],
          ),
          if (p != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.borderLight),
            const SizedBox(height: 12),
            _Fact(
              icon: Icons.cake_outlined,
              label: l10n.authAge,
              value: p.age == null ? null : '${p.age}',
              valueKey: 'profile-age-text',
            ),
            const SizedBox(height: 8),
            _Fact(
              icon: Icons.apartment_rounded,
              label: l10n.authDepartment,
              value: p.department == null
                  ? null
                  : departmentLabel(l10n, p.department!),
              valueKey: 'profile-department-text',
            ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String valueKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textMid),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(color: AppColors.textMid)),
        const Spacer(),
        Flexible(
          child: Text(
            value ?? l10n.profileNotSet,
            key: ValueKey(valueKey),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: value == null ? AppColors.textGray : AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}

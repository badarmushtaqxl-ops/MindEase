import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/auth/me.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/brand.dart';

/// Cream page with the botanical corners and the logo on top, used by all
/// login screens (Umayya's auth_screen.dart look).
class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.children, this.onBack});

  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: onBack == null
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              leading: BackButton(onPressed: onBack),
            ),
      body: Stack(
        children: [
          const Positioned(
            bottom: 0,
            right: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.bottomRight,
              size: 120,
              opacity: 0.5,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: MindEaseBrandLogo(size: 56, showWordmark: true),
                      ),
                      const SizedBox(height: 20),
                      ...children,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.textMid),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

/// Soft box with the error message (fades in; at once with reduce motion).
class AuthErrorBox extends StatelessWidget {
  const AuthErrorBox(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: Container(
        key: const ValueKey('auth-error'),
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.redBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 20,
              color: AppColors.redText,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: AppColors.redText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Calm green box for good news ("Sent again", "link on its way").
class AuthNoteBox extends StatelessWidget {
  const AuthNoteBox(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.bgGreen,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              size: 20,
              color: AppColors.teal,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

/// A big icon in a soft green circle, at the top of a message screen.
class AuthIconBadge extends StatelessWidget {
  const AuthIconBadge({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return PopIn(
      child: Container(
        width: 76,
        height: 76,
        decoration: const BoxDecoration(
          color: AppColors.bgGreen,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 36, color: AppColors.teal),
      ),
    );
  }
}

String authFailureText(AppLocalizations l10n, Object e) => switch (e) {
  AuthError(failure: AuthFailure.invalidCredentials) => l10n.authWrongPassword,
  AuthError(failure: AuthFailure.wrongPassword) => l10n.authPasswordIncorrect,
  AuthError(failure: AuthFailure.unknownEmail) => l10n.authUnknownEmail,
  AuthError(failure: AuthFailure.invalidDetails) => l10n.authInvalidDetails,
  AuthError(failure: AuthFailure.suspended) => l10n.authSuspended,
  AuthError(failure: AuthFailure.emailNotConfirmed) =>
    l10n.authEmailNotConfirmed,
  AuthError(failure: AuthFailure.weakPassword) => l10n.authPasswordWeak,
  AuthError(failure: AuthFailure.invalidEmail) => l10n.authEmailInvalid,
  AuthError(failure: AuthFailure.emailTaken) => l10n.authEmailTaken,
  AuthError(failure: AuthFailure.notAvailable) => l10n.authNotAvailable,
  AuthError(failure: AuthFailure.samePassword) => l10n.authSamePassword,
  AuthError(failure: AuthFailure.rateLimited) => l10n.authRateLimited,
  _ => l10n.authFailed,
};

/// After a login or sign-up: the role check. Asks the backend who this is
/// (GET /api/v1/me) and opens Home (student) or the counselor home. Returns
/// an error text (and logs out again) when this account cannot use the app.
Future<String?> finishLogin(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final auth = ref.read(authServiceProvider);
  try {
    final me = await ref.refresh(meProvider.future);
    if (me.role == 'admin') {
      await auth.signOut();
      return l10n.authAdminUseWeb;
    }
    if (context.mounted) {
      context.go(me.isCounselor ? AppPaths.counselorHome : AppPaths.home);
    }
    return null;
  } on ApiException catch (e) {
    await auth.signOut();
    return switch (e.code) {
      'profile_not_found' => l10n.authProfileMissing,
      'account_suspended' => l10n.authSuspended,
      _ => l10n.authFailed,
    };
  } catch (_) {
    await auth.signOut();
    return l10n.authFailed;
  }
}

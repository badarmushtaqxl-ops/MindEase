import 'package:flutter/material.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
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

/// Red box with the error message.
class AuthErrorBox extends StatelessWidget {
  const AuthErrorBox(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('auth-error'),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.redBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(message, style: const TextStyle(color: AppColors.redText)),
    );
  }
}

/// Simple email check (the server checks again).
bool looksLikeEmail(String v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

String authFailureText(AppLocalizations l10n, Object e) => switch (e) {
  AuthError(failure: AuthFailure.wrongPassword) => l10n.authWrongPassword,
  AuthError(failure: AuthFailure.emailNotConfirmed) =>
    l10n.authEmailNotConfirmed,
  AuthError(failure: AuthFailure.weakPassword) => l10n.authPasswordShort,
  AuthError(failure: AuthFailure.emailTaken) => l10n.authEmailTaken,
  _ => l10n.authFailed,
};

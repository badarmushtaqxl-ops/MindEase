import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// After sign-up when Supabase wants the email confirmed first: "We sent a
/// link to `<email>`". Resend waits 60 s between two emails. The link opens
/// the app (confirmDeepLink) and signs the student in.
class CheckEmailScreen extends ConsumerStatefulWidget {
  const CheckEmailScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<CheckEmailScreen> createState() => _CheckEmailScreenState();
}

class _CheckEmailScreenState extends ConsumerState<CheckEmailScreen> {
  String? _error;
  bool _resent = false;

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _error = null;
      _resent = false;
    });
    try {
      await ref.read(authServiceProvider).resendConfirmation(widget.email);
      if (mounted) setState(() => _resent = true);
    } catch (e) {
      if (mounted) setState(() => _error = authFailureText(l10n, e));
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthPage(
      onBack: () => context.go(AppPaths.login),
      children: [
        const Center(
          child: AuthIconBadge(icon: Icons.mark_email_unread_outlined),
        ),
        const SizedBox(height: 16),
        AuthTitle(
          title: l10n.authCheckEmailTitle,
          subtitle: l10n.authCheckEmailBody(widget.email),
        ),
        if (_error != null) AuthErrorBox(_error!),
        if (_resent)
          AuthNoteBox(l10n.authResent, key: const ValueKey('resent-note')),
        ResendButton(startCoolingDown: true, onSend: _resend),
        const SizedBox(height: 12),
        PrimaryButton(
          key: const ValueKey('check-email-to-login'),
          label: l10n.authBackToLogin,
          onPressed: () => context.go(AppPaths.login),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.notDiagnosis,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11.5, color: AppColors.textGray),
        ),
      ],
    );
  }
}

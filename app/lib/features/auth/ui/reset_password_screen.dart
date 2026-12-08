import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// "Forgot password?": Supabase sends a reset link. The same message is shown
/// whether or not the email has an account (no account probing). "Resend"
/// waits 60 s between two emails.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _send();
      setState(() => _sent = true);
    } catch (e) {
      setState(() => _error = authFailureText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() =>
      ref.read(authServiceProvider).resetPassword(normalizeEmail(_email.text));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthPage(
      onBack: () => context.pop(),
      children: [
        AuthTitle(title: l10n.authResetTitle, subtitle: l10n.authResetSubtitle),
        if (_sent) ...[
          Container(
            key: const ValueKey('reset-sent'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.mark_email_read_outlined,
                  color: AppColors.teal,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.authResetSent)),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            AuthErrorBox(_error!),
          ],
          const SizedBox(height: 16),
          ResendButton(
            startCoolingDown: true,
            onSend: () async {
              setState(() => _error = null);
              try {
                await _send();
              } catch (e) {
                if (mounted) setState(() => _error = authFailureText(l10n, e));
                rethrow;
              }
            },
          ),
        ] else
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) AuthErrorBox(_error!),
                EmailField(
                  fieldKey: const ValueKey('reset-email'),
                  controller: _email,
                  onChanged: (_) => setState(() {}),
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  key: const ValueKey('reset-submit'),
                  label: l10n.authResetSend,
                  loading: _busy,
                  onPressed: isValidEmail(_email.text) ? _submit : null,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// "Forgot password?": Supabase sends a reset link. The same message is shown
/// whether or not the email has an account (no account probing).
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
      await ref
          .read(authServiceProvider)
          .resetPassword(normalizeEmail(_email.text));
      setState(() => _sent = true);
    } catch (e) {
      setState(() => _error = authFailureText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthPage(
      onBack: () => context.pop(),
      children: [
        AuthTitle(title: l10n.authResetTitle, subtitle: l10n.authResetSubtitle),
        if (_sent)
          Container(
            key: const ValueKey('reset-sent'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(l10n.authResetSent),
          )
        else
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) AuthErrorBox(_error!),
                TextFormField(
                  key: const ValueKey('reset-email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: l10n.authEmail,
                    prefixIcon: const Icon(Icons.mail_outline_rounded),
                  ),
                  validator: (v) =>
                      isValidEmail(v ?? '') ? null : l10n.authEmailInvalid,
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  key: const ValueKey('reset-submit'),
                  label: l10n.authResetSend,
                  loading: _busy,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

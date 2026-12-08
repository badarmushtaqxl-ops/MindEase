import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';

import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/password_strength.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// "Set a new password": shown when the reset email's link opened the app
/// (the router allows nothing else while [AuthService.inPasswordRecovery]).
/// Same password rules as sign-up, the password twice (each with an eye).
/// After saving: logged out, back to sign in with the new password.
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate() || !_valid) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = ref.read(authServiceProvider);
      await auth.setNewPassword(_password.text);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      // Sign in again with the new password (the reset link's session ends).
      await auth.signOut();
      messenger.showSnackBar(
        SnackBar(
          key: const ValueKey('new-password-saved'),
          content: Text(l10n.authNewPasswordSavedSignIn),
        ),
      );
      if (mounted) context.go(AppPaths.login);
    } catch (e) {
      if (mounted) setState(() => _error = authFailureText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _valid =>
      isAllowedPassword(_password.text) &&
      passwordsMatch(_password.text, _repeat.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final valid = _valid;
    return AuthPage(
      children: [
        AuthTitle(
          title: l10n.authNewPasswordTitle,
          subtitle: l10n.authNewPasswordSubtitle,
        ),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) AuthErrorBox(_error!),
              PasswordField(
                fieldKey: const ValueKey('new-password'),
                controller: _password,
                label: l10n.authNewPassword,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    isAllowedPassword(v ?? '') ? null : l10n.authPasswordWeak,
              ),
              PasswordStrengthMeter(password: _password.text),
              const SizedBox(height: 12),
              ConfirmPasswordField(
                fieldKey: const ValueKey('new-password-repeat'),
                controller: _repeat,
                password: _password,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                key: const ValueKey('new-password-save'),
                label: l10n.authNewPasswordSave,
                loading: _busy,
                onPressed: valid ? _submit : null,
              ),
              FormIncompleteHint(visible: !valid && !_busy),
            ],
          ),
        ),
      ],
    );
  }
}

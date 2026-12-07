import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/password_strength.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// "Set a new password": shown when the reset email's link opened the app
/// (the router allows nothing else while [AuthService.inPasswordRecovery]).
/// Same password rules as sign-up. After saving, the role check opens Home
/// or the counselor portal.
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
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).setNewPassword(_password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.authNewPasswordSaved)));
      final error = await finishLogin(context, ref);
      if (mounted && error != null) setState(() => _error = error);
    } catch (e) {
      if (mounted) setState(() => _error = authFailureText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
              TextFormField(
                key: const ValueKey('new-password'),
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.authNewPassword,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                ),
                validator: (v) =>
                    isAllowedPassword(v ?? '') ? null : l10n.authPasswordWeak,
              ),
              PasswordStrengthMeter(password: _password.text),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('new-password-repeat'),
                controller: _repeat,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: l10n.authNewPasswordRepeat,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                ),
                validator: (v) =>
                    v == _password.text ? null : l10n.authPasswordsDiffer,
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                key: const ValueKey('new-password-save'),
                label: l10n.authNewPasswordSave,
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

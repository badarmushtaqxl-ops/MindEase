import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/password_strength.dart';
import '../../../core/widgets/primary_button.dart';
import '../state/admin_providers.dart';
import '../state/admin_session.dart';
import 'admin_auth_frame.dart';

/// "Set a new password" after the reset email's link opened the portal.
/// Same password rules as everywhere, the password twice (each with an eye).
/// Then back to sign in with the new password.
class AdminNewPasswordScreen extends ConsumerStatefulWidget {
  const AdminNewPasswordScreen({super.key});

  @override
  ConsumerState<AdminNewPasswordScreen> createState() =>
      _AdminNewPasswordScreenState();
}

class _AdminNewPasswordScreenState
    extends ConsumerState<AdminNewPasswordScreen> {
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
    if (!_form.currentState!.validate() ||
        !passwordsMatch(_password.text, _repeat.text)) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(adminSessionProvider).saveNewPassword(_password.text);
    } on AdminRefused catch (e) {
      _error = e.message;
    } on AuthError catch (e) {
      _error = e.failure == AuthFailure.samePassword
          ? 'Please choose a password you have not used before.'
          : 'Could not save the password. Please open the reset link again.';
    } catch (_) {
      _error = 'Cannot reach the MindEase server. Is the backend running?';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final valid =
        isAllowedPassword(_password.text) &&
        passwordsMatch(_password.text, _repeat.text);
    return AdminAuthFrame(
      title: 'Set a new password',
      subtitle: 'Choose a new password. Then sign in with it.',
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PasswordField(
                fieldKey: const ValueKey('admin-new-password'),
                controller: _password,
                label: 'New password',
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
                validator: (v) => isAllowedPassword(v ?? '')
                    ? null
                    : 'At least 8 characters with a capital, a small '
                          'letter, a number and a special character.',
              ),
              PasswordStrengthMeter(password: _password.text),
              const SizedBox(height: 14),
              ConfirmPasswordField(
                fieldKey: const ValueKey('admin-new-password-repeat'),
                controller: _repeat,
                password: _password,
                onChanged: (_) => setState(() {}),
                onFieldSubmitted: (_) => _busy || !valid ? null : _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                AdminFormMessage(
                  _error!,
                  key: const ValueKey('admin-new-password-error'),
                ),
              ],
              const SizedBox(height: 22),
              PrimaryButton(
                key: const ValueKey('admin-new-password-save'),
                label: 'Save new password',
                loading: _busy,
                onPressed: valid ? _submit : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

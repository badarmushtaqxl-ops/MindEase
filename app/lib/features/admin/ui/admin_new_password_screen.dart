import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/password_strength.dart';
import '../../../core/widgets/primary_button.dart';
import '../state/admin_providers.dart';
import '../state/admin_session.dart';

/// "Set a new password" after the reset email's link opened the portal.
/// Same password rules as everywhere. Then the usual admin-only check.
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
    if (!_form.currentState!.validate()) return;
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
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: MindEaseBrandLogo(size: 64)),
                    const SizedBox(height: 16),
                    Text(
                      'Set a new password',
                      textAlign: TextAlign.center,
                      style: text.headlineSmall,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      key: const ValueKey('admin-new-password'),
                      controller: _password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'New password',
                      ),
                      validator: (v) => isAllowedPassword(v ?? '')
                          ? null
                          : 'At least 8 characters with a capital, a small '
                                'letter, a number and a special character.',
                    ),
                    PasswordStrengthMeter(password: _password.text),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const ValueKey('admin-new-password-repeat'),
                      controller: _repeat,
                      obscureText: true,
                      onFieldSubmitted: (_) => _busy ? null : _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Repeat the new password',
                      ),
                      validator: (v) => v == _password.text
                          ? null
                          : 'The two passwords are not the same.',
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        key: const ValueKey('admin-new-password-error'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.redBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.redText),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    PrimaryButton(
                      key: const ValueKey('admin-new-password-save'),
                      label: 'Save new password',
                      loading: _busy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

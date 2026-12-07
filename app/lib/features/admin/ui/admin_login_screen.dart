import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/primary_button.dart';
import '../state/admin_providers.dart';
import '../state/admin_session.dart';

String _failureText(AuthFailure f) => switch (f) {
  AuthFailure.invalidCredentials ||
  AuthFailure.wrongPassword ||
  AuthFailure.unknownEmail => 'Email or password is not right.',
  AuthFailure.emailNotConfirmed => 'Please confirm your email first.',
  AuthFailure.suspended => 'This account is suspended.',
  _ => 'Could not sign in. Please try again.',
};

/// Admin sign in (same login as the app). Only role = admin gets in.
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = ref.read(adminSessionProvider).notice;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(adminSessionProvider)
          .signIn(normalizeEmail(_email.text), _password.text);
    } on AdminRefused catch (e) {
      _error = e.message;
    } on AuthError catch (e) {
      _error = _failureText(e.failure);
    } catch (_) {
      _error = 'Cannot reach the MindEase server. Is the backend running?';
    }
    if (mounted) setState(() => _busy = false);
  }

  /// Asks for the email and sends the reset link (it opens this portal).
  /// The same answer whether or not the email has an account.
  Future<void> _forgot() async {
    final address = await showDialog<String>(
      context: context,
      builder: (_) => _ResetDialog(initial: _email.text.trim()),
    );
    if (address == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(adminSessionProvider).sendReset(address);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'If an account exists for this email, a reset link is on its way.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not send the link. Try again.')),
      );
    }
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
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: MindEaseBrandLogo(size: 64)),
                      const SizedBox(height: 16),
                      Text(
                        'Admin portal',
                        textAlign: TextAlign.center,
                        style: text.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in with an admin account. Students and '
                        'counsellors use the MindEase app.',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        key: const ValueKey('admin-email'),
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (v) => isValidEmail(v ?? '')
                            ? null
                            : 'Enter a valid email, like name@example.com.',
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const ValueKey('admin-password'),
                        controller: _password,
                        obscureText: _hide,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _busy ? null : _submit(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          suffixIcon: IconButton(
                            tooltip: _hide ? 'Show password' : 'Hide password',
                            onPressed: () => setState(() => _hide = !_hide),
                            icon: Icon(
                              _hide
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) =>
                            (v ?? '').isEmpty ? 'Enter your password.' : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          key: const ValueKey('admin-forgot'),
                          onPressed: _busy ? null : _forgot,
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          key: const ValueKey('admin-login-error'),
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
                        key: const ValueKey('admin-sign-in'),
                        label: 'Sign in',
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
      ),
    );
  }
}

/// Asks for the email for the reset link. Owns its text field, so nothing is
/// disposed while the dialog is still closing.
class _ResetDialog extends StatefulWidget {
  const _ResetDialog({required this.initial});

  final String initial;

  @override
  State<_ResetDialog> createState() => _ResetDialogState();
}

class _ResetDialogState extends State<_ResetDialog> {
  final _key = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset password'),
      content: Form(
        key: _key,
        child: TextFormField(
          key: const ValueKey('admin-reset-email'),
          controller: _email,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Email'),
          validator: (v) => isValidEmail(v ?? '')
              ? null
              : 'Enter a valid email, like name@example.com.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('admin-reset-send'),
          onPressed: () {
            if (_key.currentState!.validate()) {
              Navigator.pop(context, normalizeEmail(_email.text));
            }
          },
          child: const Text('Send link'),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// The auth screen: "Create account" or "Sign in". After signing in, the role
/// comes from the backend (GET /api/v1/me), never from the phone: a student
/// goes Home, a counselor to the counselor home (FR0.3).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signIn = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() login) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await login();
      if (!mounted) return;
      final error = await finishLogin(context, ref);
      if (mounted && error != null) setState(() => _error = error);
    } catch (e) {
      if (mounted) setState(() => _error = authFailureText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await _run(
      () => ref
          .read(authServiceProvider)
          .signIn(email: normalizeEmail(_email.text), password: _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _signIn ? _signInForm(l10n) : _welcome(l10n);
  }

  Widget _welcome(AppLocalizations l10n) {
    return AuthPage(
      children: [
        AuthTitle(title: l10n.authWelcome, subtitle: l10n.authWelcomeSubtitle),
        PrimaryButton(
          key: const ValueKey('auth-create-account'),
          label: l10n.authCreateAccount,
          onPressed: () => context.push(AppPaths.signUp),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          key: const ValueKey('auth-sign-in'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            foregroundColor: AppColors.teal,
            side: const BorderSide(color: AppColors.teal),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: () => setState(() => _signIn = true),
          child: Text(l10n.authSignIn),
        ),
        const SizedBox(height: 20),
        TextButton(
          key: const ValueKey('auth-counselor-sign-up'),
          onPressed: () => context.push(AppPaths.counselorSignUp),
          child: Text(
            l10n.authCounselorSignUpLink,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.authCounselorNote,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.textMid),
        ),
      ],
    );
  }

  Widget _signInForm(AppLocalizations l10n) {
    final auth = ref.watch(authServiceProvider);
    return AuthPage(
      onBack: () => setState(() {
        _signIn = false;
        _error = null;
      }),
      children: [
        AuthTitle(
          title: l10n.authSignInTitle,
          subtitle: l10n.authSignInSubtitle,
        ),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) AuthErrorBox(_error!),
              TextFormField(
                key: const ValueKey('login-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(
                  labelText: l10n.authEmail,
                  prefixIcon: const Icon(Icons.mail_outline_rounded),
                ),
                validator: (v) =>
                    isValidEmail(v ?? '') ? null : l10n.authEmailInvalid,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('login-password'),
                controller: _password,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: l10n.authPassword,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _hidePassword
                        ? l10n.authShowPassword
                        : l10n.authHidePassword,
                    icon: Icon(
                      _hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                validator: (v) =>
                    (v ?? '').isEmpty ? l10n.authPasswordMissing : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                key: const ValueKey('login-submit'),
                label: l10n.authSignIn,
                loading: _busy,
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const ValueKey('login-forgot'),
                onPressed: () => context.push(AppPaths.resetPassword),
                child: Text(l10n.authForgot),
              ),
              TextButton(
                key: const ValueKey('login-sign-up'),
                onPressed: () => context.push(AppPaths.signUp),
                child: Text(l10n.authNewStudent),
              ),
              // DEV ONLY: never in a release build or with Supabase login.
              // Not translated: developers only.
              if (auth.canUseTestStudent) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    key: const ValueKey('login-test-student'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.adminFg,
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    onPressed: _busy
                        ? null
                        : () => _run(auth.continueAsTestStudent),
                    icon: const Icon(Icons.build_circle_outlined, size: 16),
                    label: const Text('Continue as test student (dev)'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

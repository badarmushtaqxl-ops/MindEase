import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/password_strength.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// Student sign-up: name, email (any valid address for the demo), department,
/// a password that meets every rule (strength bar, weak blocks sign-up) and
/// the consent box. Through the one AuthService (dev provider now, Supabase
/// later). Counselors have their own sign-up (counselor_sign_up_screen.dart).
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _department = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _agreed = false;
  String? _error;
  bool _checkEmail = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _department.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    if (!_agreed) {
      setState(() => _error = l10n.authAgreeMissing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final started = await ref
          .read(authServiceProvider)
          .signUp(
            email: normalizeEmail(_email.text),
            password: _password.text,
            fullName: _name.text,
            department: _department.text,
          );
      if (!mounted) return;
      if (started) {
        // Logged in at once: the role check opens Home.
        final error = await finishLogin(context, ref);
        if (mounted && error != null) setState(() => _error = error);
        return;
      }
      setState(() => _checkEmail = true);
    } catch (e) {
      setState(() => _error = authFailureText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_checkEmail) {
      return AuthPage(
        onBack: () => context.go(AppPaths.login),
        children: [
          AuthTitle(
            title: l10n.authSignUpDone,
            subtitle: l10n.authSignUpDoneBody,
          ),
          PrimaryButton(
            key: const ValueKey('sign-up-to-login'),
            label: l10n.authBackToLogin,
            onPressed: () => context.go(AppPaths.login),
          ),
        ],
      );
    }
    return AuthPage(
      onBack: () => context.pop(),
      children: [
        AuthTitle(
          title: l10n.authSignUpTitle,
          subtitle: l10n.authSignUpSubtitle,
        ),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) AuthErrorBox(_error!),
              TextFormField(
                key: const ValueKey('sign-up-name'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(
                  labelText: l10n.authFullName,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (v) =>
                    (v ?? '').trim().length < 2 ? l10n.authNameMissing : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('sign-up-email'),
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
                key: const ValueKey('sign-up-department'),
                controller: _department,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.authDepartment,
                  prefixIcon: const Icon(Icons.apartment_rounded),
                ),
                validator: (v) => (v ?? '').trim().length < 2
                    ? l10n.authDepartmentMissing
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('sign-up-password'),
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.authPassword,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                ),
                validator: (v) =>
                    isAllowedPassword(v ?? '') ? null : l10n.authPasswordWeak,
              ),
              PasswordStrengthMeter(password: _password.text),
              const SizedBox(height: 8),
              CheckboxListTile(
                key: const ValueKey('sign-up-agree'),
                value: _agreed,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.teal,
                onChanged: (v) => setState(() => _agreed = v ?? false),
                title: Text(
                  l10n.authAgree,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                key: const ValueKey('sign-up-submit'),
                label: l10n.authCreateAccount,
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

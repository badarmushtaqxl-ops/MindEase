import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// Student sign-up (Supabase Auth). Counselor accounts are made and verified
/// by the admin, never here.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  static const minPassword = 8;

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _agreed = false;
  String? _error;
  bool _checkEmail = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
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
          .read(authGatewayProvider)
          .signUp(
            email: _email.text,
            password: _password.text,
            fullName: _name.text,
          );
      if (started) {
        // A session started: the login screen checks the role and goes on.
        await ref.read(authGatewayProvider).signOut();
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
                    looksLikeEmail(v ?? '') ? null : l10n.authEmailInvalid,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('sign-up-password'),
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: l10n.authPassword,
                  helperText: l10n.authPasswordRule(minPassword),
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                ),
                validator: (v) => (v ?? '').length < minPassword
                    ? l10n.authPasswordShort
                    : null,
              ),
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

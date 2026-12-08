import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/password_strength.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// Student sign-up: name (letters only), email, age and department
/// (dropdowns from credentials.dart), a password that meets every rule
/// (strength bar), the same password again, and the consent box. The button
/// stays off until everything is valid; each error shows under its field.
/// The server checks every rule again (sign-up trigger / dev-auth).
/// Counselors have their own sign-up (counselor_sign_up_screen.dart).
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  int? _age;
  String? _department;
  bool _busy = false;
  bool _agreed = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _valid =>
      isValidName(_name.text) &&
      isValidEmail(_email.text) &&
      isValidAge(_age) &&
      isValidDepartment(_department) &&
      isAllowedPassword(_password.text) &&
      passwordsMatch(_password.text, _confirm.text) &&
      _agreed;

  void _changed([Object? _]) => setState(() {});

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate() || !_valid) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final email = normalizeEmail(_email.text);
    try {
      final started = await ref
          .read(authServiceProvider)
          .signUp(
            email: email,
            password: _password.text,
            fullName: normalizeName(_name.text),
            age: _age!,
            department: _department!,
          );
      if (!mounted) return;
      if (started) {
        // Logged in at once: the role check opens Home.
        final error = await finishLogin(context, ref);
        if (mounted && error != null) setState(() => _error = error);
        return;
      }
      context.go(AppPaths.checkEmailFor(email));
    } catch (e) {
      setState(() => _error = authFailureText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final valid = _valid;
    return AuthPage(
      onBack: () => context.pop(),
      children: [
        AuthTitle(
          title: l10n.authSignUpTitle,
          subtitle: l10n.authSignUpSubtitle,
        ),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) AuthErrorBox(_error!),
                NameField(
                  fieldKey: const ValueKey('sign-up-name'),
                  controller: _name,
                  onChanged: _changed,
                ),
                const SizedBox(height: 12),
                EmailField(
                  fieldKey: const ValueKey('sign-up-email'),
                  controller: _email,
                  onChanged: _changed,
                ),
                const SizedBox(height: 12),
                AgeDropdown(
                  fieldKey: const ValueKey('sign-up-age'),
                  value: _age,
                  onChanged: (v) => setState(() => _age = v),
                ),
                const SizedBox(height: 12),
                DepartmentDropdown(
                  fieldKey: const ValueKey('sign-up-department'),
                  value: _department,
                  onChanged: (v) => setState(() => _department = v),
                ),
                const SizedBox(height: 12),
                PasswordField(
                  fieldKey: const ValueKey('sign-up-password'),
                  controller: _password,
                  label: l10n.authPassword,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  onChanged: _changed,
                  validator: (v) =>
                      isAllowedPassword(v ?? '') ? null : l10n.authPasswordWeak,
                ),
                PasswordStrengthMeter(password: _password.text),
                const SizedBox(height: 12),
                ConfirmPasswordField(
                  fieldKey: const ValueKey('sign-up-confirm'),
                  controller: _confirm,
                  password: _password,
                  onChanged: _changed,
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
                  onPressed: valid ? _submit : null,
                ),
                FormIncompleteHint(visible: !valid && !_busy),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

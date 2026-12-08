import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// Counselor sign-up: name, email, qualification / title, fee, password and
/// the consent box. The account starts NOT verified: after sign-up the
/// counselor sees "waiting for approval" until the admin checks it (rule 11).
/// The phone only says "this is the counselor form"; the backend (dev route)
/// or the database's sign-up trigger (Supabase) makes an UNVERIFIED
/// counselor — never verified, never an admin.
class CounselorSignUpScreen extends ConsumerStatefulWidget {
  const CounselorSignUpScreen({super.key});

  static const maxFee = 100000;

  @override
  ConsumerState<CounselorSignUpScreen> createState() =>
      _CounselorSignUpScreenState();
}

class _CounselorSignUpScreenState extends ConsumerState<CounselorSignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _title = TextEditingController();
  final _fee = TextEditingController(text: '0');
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _agreed = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _title.dispose();
    _fee.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _feeOk {
    final fee = int.tryParse(_fee.text.trim());
    return fee != null && fee >= 0 && fee <= CounselorSignUpScreen.maxFee;
  }

  bool get _valid =>
      isValidName(_name.text) &&
      isValidEmail(_email.text) &&
      _title.text.trim().length >= 2 &&
      _feeOk &&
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
    try {
      final started = await ref
          .read(authServiceProvider)
          .signUpCounselor(
            email: normalizeEmail(_email.text),
            password: _password.text,
            fullName: normalizeName(_name.text),
            title: _title.text,
            feePkr: int.parse(_fee.text.trim()),
          );
      if (!mounted) return;
      if (started) {
        // The role check opens the counselor portal (waiting screen first).
        final error = await finishLogin(context, ref);
        if (mounted && error != null) setState(() => _error = error);
        return;
      }
      context.go(AppPaths.checkEmailFor(normalizeEmail(_email.text)));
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
          title: l10n.authCounselorSignUpTitle,
          subtitle: l10n.authCounselorSignUpSubtitle,
        ),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) AuthErrorBox(_error!),
              NameField(
                fieldKey: const ValueKey('c-sign-up-name'),
                controller: _name,
                onChanged: _changed,
              ),
              const SizedBox(height: 12),
              EmailField(
                fieldKey: const ValueKey('c-sign-up-email'),
                controller: _email,
                onChanged: _changed,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('c-sign-up-title'),
                controller: _title,
                textCapitalization: TextCapitalization.words,
                maxLength: 120,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: _changed,
                decoration: InputDecoration(
                  labelText: l10n.authCounselorQualification,
                  helperText: l10n.authCounselorTitleHelp,
                  counterText: '',
                  prefixIcon: const Icon(Icons.workspace_premium_outlined),
                ),
                validator: (v) => (v ?? '').trim().length < 2
                    ? l10n.authCounselorTitleMissing
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('c-sign-up-fee'),
                controller: _fee,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: _changed,
                decoration: InputDecoration(
                  labelText: l10n.authCounselorFee,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
                validator: (v) {
                  final fee = int.tryParse((v ?? '').trim());
                  return fee == null ||
                          fee < 0 ||
                          fee > CounselorSignUpScreen.maxFee
                      ? l10n.authCounselorFeeInvalid
                      : null;
                },
              ),
              const SizedBox(height: 12),
              PasswordField(
                fieldKey: const ValueKey('c-sign-up-password'),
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
                fieldKey: const ValueKey('c-sign-up-confirm'),
                controller: _confirm,
                password: _password,
                onChanged: _changed,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                key: const ValueKey('c-sign-up-agree'),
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
                key: const ValueKey('c-sign-up-submit'),
                label: l10n.authCounselorCreate,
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

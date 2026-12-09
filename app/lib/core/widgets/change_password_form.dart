import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../validation/credentials.dart';
import 'app_snack.dart';
import 'form_fields.dart';
import 'password_strength.dart';
import 'primary_button.dart';

/// "Change password" for every role (student profile, counselor profile,
/// admin profile menu): current password, new password with the strength
/// bar, confirm — each with an eye. The same password rules as sign-up.
/// [onSubmit] does the change (AuthService.changePassword); [onDone] runs
/// after it worked (close the sheet / dialog and say so).
class ChangePasswordForm extends StatefulWidget {
  const ChangePasswordForm({
    super.key,
    required this.onSubmit,
    required this.onDone,
  });

  final Future<void> Function(String current, String next) onSubmit;
  final VoidCallback onDone;

  @override
  State<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<ChangePasswordForm> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  bool get _valid =>
      _current.text.isNotEmpty &&
      isAllowedPassword(_next.text) &&
      passwordsMatch(_next.text, _repeat.text);

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate() || !_valid) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_current.text, _next.text);
      if (mounted) widget.onDone();
      return;
    } on AuthError catch (e) {
      _error = switch (e.failure) {
        AuthFailure.wrongPassword ||
        AuthFailure.invalidCredentials => l10n.pwWrongCurrent,
        AuthFailure.samePassword => l10n.authSamePassword,
        AuthFailure.rateLimited => l10n.pwTooMany,
        AuthFailure.weakPassword => l10n.authPasswordRule(passwordMin),
        _ => l10n.pwChangeFailed,
      };
    } catch (_) {
      _error = l10n.pwChangeFailed;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            PasswordField(
              fieldKey: const ValueKey('pw-current'),
              controller: _current,
              label: l10n.pwCurrent,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() => _error = null),
              validator: (v) =>
                  (v ?? '').isEmpty ? l10n.pwWrongCurrent : null,
            ),
            const SizedBox(height: 14),
            PasswordField(
              fieldKey: const ValueKey('pw-new'),
              controller: _next,
              label: l10n.authNewPassword,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() => _error = null),
              validator: (v) => isAllowedPassword(v ?? '')
                  ? null
                  : l10n.authPasswordRule(passwordMin),
            ),
            PasswordStrengthMeter(password: _next.text),
            const SizedBox(height: 14),
            ConfirmPasswordField(
              fieldKey: const ValueKey('pw-repeat'),
              controller: _repeat,
              password: _next,
              onChanged: (_) => setState(() => _error = null),
              onFieldSubmitted: (_) => _busy || !_valid ? null : _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                key: const ValueKey('pw-error'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.redBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.redText,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppColors.redText),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              key: const ValueKey('pw-save'),
              label: l10n.pwChangeSave,
              loading: _busy,
              onPressed: _valid ? _submit : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// The phone's "Change password" sheet (student and counselor profile).
Future<void> showChangePasswordSheet(
  BuildContext context,
  AuthService auth,
) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bgCream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      return Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            key: const ValueKey('change-password-sheet'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.pwChangeTitle,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.pwChangeSub,
                style: const TextStyle(color: AppColors.textMid),
              ),
              const SizedBox(height: 18),
              ChangePasswordForm(
                onSubmit: (current, next) =>
                    auth.changePassword(current: current, next: next),
                onDone: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (changed == true && context.mounted) {
    showAppSnack(
      context,
      AppLocalizations.of(context).pwChanged,
      kind: SnackKind.success,
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../validation/credentials.dart';

/// Form fields shared by every sign-up, login and profile form (app and
/// admin). The rules come from core/validation/credentials.dart; the backend
/// and the sign-up trigger check the same rules again.

/// A password field with an eye button to show / hide what was typed.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.label,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.autofillHints = const [AutofillHints.password],
    this.textInputAction,
    this.autovalidate = true,
  });

  /// Key of the text field itself (tests type into it).
  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final Iterable<String> autofillHints;
  final TextInputAction? textInputAction;

  /// Show the error under the field as soon as the user has typed in it.
  final bool autovalidate;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      key: widget.fieldKey,
      controller: widget.controller,
      obscureText: _hidden,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      autovalidateMode: widget.autovalidate
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          key: ValueKey('${_keyText(widget.fieldKey)}-eye'),
          tooltip: _hidden ? l10n.authShowPassword : l10n.authHidePassword,
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
    );
  }
}

String _keyText(Key key) =>
    key is ValueKey<String> ? key.value : key.toString();

/// "Confirm password": its own eye; "Passwords do not match" until it does.
class ConfirmPasswordField extends StatelessWidget {
  const ConfirmPasswordField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.password,
    this.label,
    this.onChanged,
    this.onFieldSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;

  /// The first password field (read when validating).
  final TextEditingController password;
  final String? label;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PasswordField(
      fieldKey: fieldKey,
      controller: controller,
      label: label ?? l10n.authConfirmPassword,
      autofillHints: const [AutofillHints.newPassword],
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      validator: (v) => passwordsMatch(password.text, v ?? '')
          ? null
          : l10n.authPasswordsDiffer,
    );
  }
}

/// Both typed and the same.
bool passwordsMatch(String password, String confirm) =>
    confirm.isNotEmpty && confirm == password;

/// The full-name field: letters and single spaces only.
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.fieldKey,
    required this.controller,
    this.onChanged,
    this.label,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      key: fieldKey,
      controller: controller,
      textCapitalization: TextCapitalization.words,
      autofillHints: const [AutofillHints.name],
      textInputAction: TextInputAction.next,
      maxLength: nameMax + 10, // room for spaces that are trimmed
      buildCounter: (
        _, {
        required currentLength,
        required isFocused,
        maxLength,
      }) => null,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label ?? l10n.authFullName,
        prefixIcon: const Icon(Icons.person_outline_rounded),
      ),
      validator: (v) => isValidName(v ?? '') ? null : l10n.authNameLettersOnly,
    );
  }
}

/// The email field: trimmed, lower case, name@domain.tld.
class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.fieldKey,
    required this.controller,
    this.onChanged,
    this.onFieldSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      textInputAction: TextInputAction.next,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      decoration: InputDecoration(
        labelText: l10n.authEmail,
        prefixIcon: const Icon(Icons.mail_outline_rounded),
      ),
      validator: (v) => isValidEmail(v ?? '') ? null : l10n.authEmailInvalid,
    );
  }
}

/// The department's name in the app language.
String departmentLabel(AppLocalizations l10n, String code) => switch (code) {
  'cs' => l10n.deptCs,
  'se' => l10n.deptSe,
  'ece' => l10n.deptEce,
  'me' => l10n.deptMe,
  'ce' => l10n.deptCe,
  'ms' => l10n.deptMs,
  'math' => l10n.deptMath,
  'phy' => l10n.deptPhy,
  'hum' => l10n.deptHum,
  'other' => l10n.deptOther,
  _ => code,
};

/// Age: a dropdown from [ageMin] to [ageMax] (one constant in credentials.dart).
class AgeDropdown extends StatelessWidget {
  const AgeDropdown({
    super.key,
    required this.fieldKey,
    required this.value,
    required this.onChanged,
  });

  final Key fieldKey;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<int>(
      key: fieldKey,
      initialValue: isValidAge(value) ? value : null,
      isExpanded: true,
      menuMaxHeight: 320,
      borderRadius: BorderRadius.circular(16),
      dropdownColor: AppColors.surface,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: l10n.authAge,
        prefixIcon: const Icon(Icons.cake_outlined),
      ),
      items: [
        for (final a in ages)
          DropdownMenuItem(
            key: ValueKey('age-$a'),
            value: a,
            child: Text('$a'),
          ),
      ],
      onChanged: onChanged,
      validator: (v) =>
          isValidAge(v) ? null : l10n.authAgeMissing(ageMin, ageMax),
    );
  }
}

/// Department: a dropdown from the one list in credentials.dart.
class DepartmentDropdown extends StatelessWidget {
  const DepartmentDropdown({
    super.key,
    required this.fieldKey,
    required this.value,
    required this.onChanged,
  });

  final Key fieldKey;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<String>(
      key: fieldKey,
      initialValue: isValidDepartment(value) ? value : null,
      isExpanded: true,
      menuMaxHeight: 360,
      borderRadius: BorderRadius.circular(16),
      dropdownColor: AppColors.surface,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: l10n.authDepartment,
        prefixIcon: const Icon(Icons.apartment_rounded),
      ),
      items: [
        for (final d in departments)
          DropdownMenuItem(
            key: ValueKey('dept-$d'),
            value: d,
            child: Text(
              departmentLabel(l10n, d),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
      validator: (v) =>
          isValidDepartment(v) ? null : l10n.authDepartmentMissing,
    );
  }
}

/// A small line under a disabled submit button: why it cannot be pressed yet.
class FormIncompleteHint extends StatelessWidget {
  const FormIncompleteHint({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: visible
          ? Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                AppLocalizations.of(context).authFormIncomplete,
                key: const ValueKey('form-incomplete'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMid,
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}

/// "Resend email" that waits [cooldown] between two sends (60 s), showing
/// the seconds left. [onSend] does the sending; its errors are the caller's.
class ResendButton extends StatefulWidget {
  const ResendButton({
    super.key,
    required this.onSend,
    this.cooldown = const Duration(seconds: 60),
    this.startCoolingDown = false,
    this.label,
  });

  final Future<void> Function() onSend;

  /// Instead of "Resend email".
  final String? label;
  final Duration cooldown;

  /// True right after the first email went out (the sign-up itself).
  final bool startCoolingDown;

  @override
  State<ResendButton> createState() => _ResendButtonState();
}

class _ResendButtonState extends State<ResendButton> {
  Timer? _timer;
  int _left = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.startCoolingDown) _cool();
  }

  void _cool() {
    _timer?.cancel();
    setState(() => _left = widget.cooldown.inSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    try {
      await widget.onSend();
      if (mounted) _cool();
    } catch (_) {
      // [onSend] shows its own error and rethrows: no cool-down then, so the
      // student can try again at once.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final waiting = _left > 0;
    return OutlinedButton.icon(
      key: const ValueKey('resend-email'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: AppColors.teal,
        side: const BorderSide(color: AppColors.borderGreen),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: waiting || _busy ? null : _send,
      icon: _busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.forward_to_inbox_rounded, size: 20),
      label: Text(
        waiting ? l10n.authResendIn(_left) : widget.label ?? l10n.authResend,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/profile_api.dart';

/// Opens the profile form as a bottom sheet. [completing]: the one-time
/// "Complete your profile" ask after login (with "Skip for now").
/// Returns true when saved.
Future<bool> showEditProfileSheet(
  BuildContext context,
  StudentProfile profile, {
  bool completing = false,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bgCream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => EditProfileSheet(profile: profile, completing: completing),
  );
  return saved ?? false;
}

class EditProfileSheet extends ConsumerStatefulWidget {
  const EditProfileSheet({
    super.key,
    required this.profile,
    this.completing = false,
  });

  final StudentProfile profile;
  final bool completing;

  @override
  ConsumerState<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<EditProfileSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late int? _age = widget.profile.age;
  late String? _department = widget.profile.department;
  bool _busy = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid =>
      isValidName(_name.text) &&
      isValidAge(_age) &&
      isValidDepartment(_department);

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate() || !_valid) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await saveProfile(
        ref,
        fullName: _name.text,
        age: _age!,
        department: _department!,
      );
      if (!mounted) return;
      setState(() => _done = true);
      await Future<void>.delayed(
        Motion.of(context, const Duration(milliseconds: 700)),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e.code) {
            'invalid_name' => l10n.authNameLettersOnly,
            'age_out_of_range' => l10n.authAgeMissing(ageMin, ageMax),
            'unknown_department' => l10n.authDepartmentMissing,
            _ => l10n.profileSaveFailed,
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final valid = _valid;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: AnimatedSwitcher(
        duration: Motion.of(context, Motion.medium),
        child: _done
            ? Column(
                key: const ValueKey('profile-saved'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 24),
                  const SuccessCheck(),
                  const SizedBox(height: 12),
                  Text(
                    l10n.profileSaved,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.teal,
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              )
            : Form(
                key: _form,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.borderGreen,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        widget.completing
                            ? l10n.profileCompleteTitle
                            : l10n.profileEdit,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.teal,
                        ),
                      ),
                      if (widget.completing) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.profileCompleteBody,
                          style: const TextStyle(color: AppColors.textMid),
                        ),
                      ],
                      const SizedBox(height: 18),
                      if (_error != null) ...[
                        Text(
                          _error!,
                          key: const ValueKey('profile-error'),
                          style: const TextStyle(color: AppColors.redText),
                        ),
                        const SizedBox(height: 12),
                      ],
                      NameField(
                        fieldKey: const ValueKey('profile-name'),
                        controller: _name,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      AgeDropdown(
                        fieldKey: const ValueKey('profile-age'),
                        value: _age,
                        onChanged: (v) => setState(() => _age = v),
                      ),
                      const SizedBox(height: 12),
                      DepartmentDropdown(
                        fieldKey: const ValueKey('profile-department'),
                        value: _department,
                        onChanged: (v) => setState(() => _department = v),
                      ),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        key: const ValueKey('profile-save'),
                        label: l10n.profileSave,
                        loading: _busy,
                        showArrow: false,
                        onPressed: valid ? _save : null,
                      ),
                      if (widget.completing)
                        TextButton(
                          key: const ValueKey('profile-skip'),
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(l10n.profileCompleteSkip),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

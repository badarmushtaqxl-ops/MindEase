import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/me.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

enum LoginRole { student, counselor }

/// Choose a role, then log in (Supabase Auth only). The role is then checked
/// against the backend (GET /api/v1/me): a student can never open the
/// counselor portal and the other way round (FR0.3).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  LoginRole? _role;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ref.read(authGatewayProvider);
    try {
      await auth.signIn(email: _email.text, password: _password.text);
      final me = await ref.refresh(meProvider.future);
      final wanted = _role == LoginRole.student ? 'student' : 'counselor';
      if (me.role != wanted) {
        await auth.signOut();
        setState(
          () => _error = me.role == 'admin'
              ? l10n.authAdminUseWeb
              : (me.isStudent ? l10n.authNotCounselor : l10n.authNotStudent),
        );
        return;
      }
      if (mounted) {
        context.go(me.isStudent ? AppPaths.home : AppPaths.counselorHome);
      }
    } on ApiException catch (e) {
      await auth.signOut();
      setState(
        () => _error = e.code == 'profile_not_found'
            ? l10n.authProfileMissing
            : (e.code == 'account_suspended'
                  ? l10n.authSuspended
                  : l10n.authFailed),
      );
    } catch (e) {
      setState(() => _error = authFailureText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_role == null) return _chooseRole(l10n);
    final student = _role == LoginRole.student;
    return AuthPage(
      onBack: () => setState(() {
        _role = null;
        _error = null;
      }),
      children: [
        AuthTitle(
          title: student ? l10n.authStudentTitle : l10n.authCounselorTitle,
          subtitle: student
              ? l10n.authStudentSubtitle
              : l10n.authCounselorSubtitle,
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
                    looksLikeEmail(v ?? '') ? null : l10n.authEmailInvalid,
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
              if (student)
                TextButton(
                  key: const ValueKey('login-sign-up'),
                  onPressed: () => context.push(AppPaths.signUp),
                  child: Text(l10n.authNewStudent),
                )
              else
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgPurple,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    l10n.authCounselorNote,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chooseRole(AppLocalizations l10n) {
    return AuthPage(
      children: [
        AuthTitle(title: l10n.authWelcome, subtitle: l10n.authChooseRole),
        _RoleCard(
          key: const ValueKey('role-student'),
          icon: Icons.school_outlined,
          bg: AppColors.studentBg,
          fg: AppColors.studentFg,
          title: l10n.authRoleStudent,
          subtitle: l10n.authRoleStudentHelp,
          onTap: () => setState(() => _role = LoginRole.student),
        ),
        const SizedBox(height: 12),
        _RoleCard(
          key: const ValueKey('role-counselor'),
          icon: Icons.volunteer_activism_outlined,
          bg: AppColors.counselorBg,
          fg: AppColors.counselorFg,
          title: l10n.authRoleCounselor,
          subtitle: l10n.authRoleCounselorHelp,
          onTap: () => setState(() => _role = LoginRole.counselor),
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    super.key,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color bg;
  final Color fg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: fg),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMid,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.adaptive.arrow_forward_rounded, color: fg),
        ],
      ),
    );
  }
}

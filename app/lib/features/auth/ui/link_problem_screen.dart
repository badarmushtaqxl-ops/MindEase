import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import 'auth_widgets.dart';

/// An email link (confirm sign-up or reset password) opened the app but did
/// not work: expired or already used. Says so plainly and offers a new link.
/// The same text whatever the email (never tells whether an account exists).
class LinkProblemScreen extends ConsumerStatefulWidget {
  const LinkProblemScreen({super.key});

  @override
  ConsumerState<LinkProblemScreen> createState() => _LinkProblemScreenState();
}

class _LinkProblemScreenState extends ConsumerState<LinkProblemScreen> {
  final _email = TextEditingController();
  late final AuthLinkProblem _problem;
  String? _error;
  String? _note;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authServiceProvider);
    _problem = auth.linkProblem ?? AuthLinkProblem.expired;
    // Seen: the router lets the student leave this screen again.
    auth.clearLinkProblem();
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send(Future<void> Function(String email) send) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _error = null;
      _note = null;
    });
    try {
      await send(normalizeEmail(_email.text));
      if (mounted) setState(() => _note = l10n.authResetSent);
    } catch (e) {
      if (mounted) setState(() => _error = authFailureText(l10n, e));
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(authServiceProvider);
    final ok = isValidEmail(_email.text);
    return AuthPage(
      onBack: () => context.go(AppPaths.login),
      children: [
        const Center(child: AuthIconBadge(icon: Icons.link_off_rounded)),
        const SizedBox(height: 16),
        AuthTitle(
          title: l10n.authLinkProblemTitle,
          subtitle: _problem == AuthLinkProblem.expired
              ? l10n.authLinkExpiredBody
              : l10n.authLinkInvalidBody,
        ),
        PrimaryButton(
          key: const ValueKey('link-problem-sign-in'),
          label: l10n.authSignIn,
          onPressed: () => context.go(AppPaths.login),
        ),
        const SizedBox(height: 20),
        if (_error != null) AuthErrorBox(_error!),
        if (_note != null)
          AuthNoteBox(_note!, key: const ValueKey('link-problem-sent')),
        EmailField(
          fieldKey: const ValueKey('link-problem-email'),
          controller: _email,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        if (ok) ...[
          _NewLinkButton(
            key: const ValueKey('link-problem-confirm'),
            label: l10n.authSendNewConfirmLink,
            onSend: () => _send(auth.resendConfirmation),
          ),
          const SizedBox(height: 8),
          _NewLinkButton(
            key: const ValueKey('link-problem-reset'),
            label: l10n.authSendNewResetLink,
            onSend: () => _send(auth.resetPassword),
          ),
        ],
      ],
    );
  }
}

class _NewLinkButton extends StatefulWidget {
  const _NewLinkButton({super.key, required this.label, required this.onSend});

  final String label;
  final Future<void> Function() onSend;

  @override
  State<_NewLinkButton> createState() => _NewLinkButtonState();
}

class _NewLinkButtonState extends State<_NewLinkButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: _busy
          ? null
          : () async {
              setState(() => _busy = true);
              try {
                await widget.onSend();
              } catch (_) {
                // shown by the screen
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
      icon: const Icon(Icons.forward_to_inbox_rounded, size: 18),
      label: Text(widget.label),
    );
  }
}

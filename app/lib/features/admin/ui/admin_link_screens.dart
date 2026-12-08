import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/providers.dart';
import '../../../core/validation/credentials.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../state/admin_providers.dart';
import 'admin_auth_frame.dart';

/// A student's / counselor's "Confirm your email" link opened this page
/// (http://localhost:5555, e.g. the email was opened on a laptop). The email
/// IS confirmed; they sign in on the phone app, not here.
class AdminEmailConfirmedScreen extends ConsumerWidget {
  const AdminEmailConfirmedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AdminAuthFrame(
      icon: Icons.mark_email_read_outlined,
      title: 'Email confirmed',
      subtitle:
          'Your email is confirmed. Now sign in on the MindEase app on your '
          'phone.\n\nآپ کی ای میل کنفرم ہو گئی ہے۔ اب فون پر MindEase ایپ میں سائن اِن کریں۔',
      children: [
        const Center(child: SuccessCheck(size: 56)),
        const SizedBox(height: 18),
        TextButton(
          key: const ValueKey('admin-confirmed-to-login'),
          onPressed: () => ref.read(adminSessionProvider).toLogin(),
          child: const Text('I am an admin: sign in here'),
        ),
      ],
    );
  }
}

/// An email link opened the portal but expired or was already used.
/// The same answer whether or not the email has an account.
class AdminLinkProblemScreen extends ConsumerStatefulWidget {
  const AdminLinkProblemScreen({super.key});

  @override
  ConsumerState<AdminLinkProblemScreen> createState() =>
      _AdminLinkProblemScreenState();
}

class _AdminLinkProblemScreenState
    extends ConsumerState<AdminLinkProblemScreen> {
  final _email = TextEditingController();
  late final AuthLinkProblem _problem;
  String? _message;
  bool _good = false;

  @override
  void initState() {
    super.initState();
    _problem =
        ref.read(authServiceProvider).linkProblem ?? AuthLinkProblem.expired;
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    try {
      await ref
          .read(adminSessionProvider)
          .sendReset(normalizeEmail(_email.text));
      setState(() {
        _good = true;
        _message =
            'If an account exists for this email, a new link is on its way.';
      });
    } on AuthError catch (e) {
      setState(() {
        _good = false;
        _message = e.failure == AuthFailure.rateLimited
            ? 'Too many emails in a short time. Please wait a minute.'
            : 'Could not send the link. Try again.';
      });
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminAuthFrame(
      icon: Icons.link_off_rounded,
      title: 'This link no longer works',
      subtitle: _problem == AuthLinkProblem.expired
          ? 'The link has expired or was already used. Ask for a new one, '
                'or sign in if you already set your password.'
          : 'Something is wrong with this link. Please ask for a new one.',
      children: [
        if (_message != null) ...[
          AdminFormMessage(
            _message!,
            key: const ValueKey('admin-link-message'),
            good: _good,
          ),
          const SizedBox(height: 14),
        ],
        EmailField(
          fieldKey: const ValueKey('admin-link-email'),
          controller: _email,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        if (isValidEmail(_email.text)) ...[
          ResendButton(label: 'Send a new reset link', onSend: _send),
          const SizedBox(height: 14),
        ],
        PrimaryButton(
          key: const ValueKey('admin-link-to-login'),
          label: 'Back to sign in',
          onPressed: () => ref.read(adminSessionProvider).toLogin(),
        ),
      ],
    );
  }
}

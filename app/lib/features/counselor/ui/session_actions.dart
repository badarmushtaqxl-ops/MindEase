import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/app_snack.dart';
import '../data/counselor_api.dart';
import '../state/counselor_providers.dart';
import '../../../core/network/network_banner.dart';

/// Accept (with an optional https meeting link), decline, mark completed.
/// The database's status guard decides what is allowed; when it says no
/// (someone else changed the booking first) the list is reloaded.
class SessionActions {
  const SessionActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  CounselorApi get _api => ref.read(counselorApiProvider);

  Future<void> accept(Session s) async {
    final link = await showDialog<String>(
      context: context,
      builder: (_) => const _AcceptDialog(),
    );
    if (link == null) return; // closed without accepting
    await _run(
      () => _api.accept(s.id, meetingLink: link),
      (l10n) => l10n.cAccepted,
    );
  }

  Future<void> decline(Session s) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cDeclineTitle),
        content: Text(l10n.cDeclineBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cGoBack),
          ),
          TextButton(
            key: const ValueKey('decline-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.cDecline),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => _api.reject(s.id), (l10n) => l10n.cDeclined);
  }

  Future<void> complete(Session s) =>
      _run(() => _api.complete(s.id), (l10n) => l10n.cCompleted);

  Future<void> _run(
    Future<void> Function() call,
    String Function(AppLocalizations) done,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await call();
      if (context.mounted) {
        showAppSnack(context, done(l10n), kind: SnackKind.success);
      }
    } on ApiException catch (e) {
      if (!context.mounted) return;
      final text = switch (e.code) {
        'status_change_not_allowed' ||
        'appointment_not_found' => l10n.cNotAllowed,
        'validation_error' => l10n.cLinkInvalid,
        _ => apiErrorText(l10n, e),
      };
      showAppSnack(context, text, kind: SnackKind.error);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, l10n.commonError, kind: SnackKind.error);
      }
    }
    ref.invalidate(sessionsProvider);
  }
}

/// Returns the link ('' = none) on Accept, null on Go back.
class _AcceptDialog extends StatefulWidget {
  const _AcceptDialog();

  @override
  State<_AcceptDialog> createState() => _AcceptDialogState();
}

class _AcceptDialogState extends State<_AcceptDialog> {
  final _link = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _accept() {
    final l10n = AppLocalizations.of(context);
    final v = _link.text.trim();
    final ok =
        v.isEmpty ||
        (v.startsWith('https://') &&
            v.length <= 300 &&
            (Uri.tryParse(v)?.host.isNotEmpty ?? false));
    if (!ok) {
      setState(() => _error = l10n.cLinkInvalid);
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.cAcceptTitle),
      content: TextField(
        key: const ValueKey('accept-link'),
        controller: _link,
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          labelText: l10n.cMeetingLink,
          helperText: l10n.cMeetingLinkHelp,
          helperMaxLines: 2,
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cGoBack),
        ),
        TextButton(
          key: const ValueKey('accept-confirm'),
          onPressed: _accept,
          child: Text(l10n.cAccept),
        ),
      ],
    );
  }
}

/// Decline + Accept side by side under a request.
class RequestButtons extends ConsumerWidget {
  const RequestButtons({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final actions = SessionActions(context, ref);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            key: ValueKey('decline-${session.id}'),
            onPressed: () => actions.decline(session),
            child: Text(l10n.cDecline),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            key: ValueKey('accept-${session.id}'),
            onPressed: () => actions.accept(session),
            child: Text(l10n.cAccept),
          ),
        ),
      ],
    );
  }
}

/// "Mark completed" under a confirmed session that is over.
class CompleteButton extends ConsumerWidget {
  const CompleteButton({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: ValueKey('complete-${session.id}'),
        onPressed: () => SessionActions(context, ref).complete(session),
        icon: const Icon(Icons.task_alt_rounded),
        label: Text(l10n.cComplete),
      ),
    );
  }
}

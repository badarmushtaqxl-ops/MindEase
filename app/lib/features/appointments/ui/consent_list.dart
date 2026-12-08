import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/state_views.dart';
import '../data/appointments_api.dart';
import '../state/appointments_providers.dart';
import '../../../core/network/network_banner.dart';

/// Sharing consent per counselor (rule 13): while on, that counselor may see
/// this student's results, trends, habits, diary and chats. Off works at once.
class ConsentList extends ConsumerWidget {
  const ConsentList({super.key});

  Future<void> _set(
    BuildContext context,
    WidgetRef ref,
    Counselor c,
    bool on,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (on) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.consentConfirmTitle(c.name)),
          content: Text(l10n.consentConfirmBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.consentNo),
            ),
            TextButton(
              key: const ValueKey('consent-confirm'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.consentYes),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await ref.read(appointmentsApiProvider).setConsent(c.id, on);
      ref.invalidate(consentsProvider);
      if (context.mounted) {
        showAppSnack(
          context,
          on ? l10n.consentOn(c.name) : l10n.consentOff(c.name),
          kind: SnackKind.success,
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        showAppSnack(
          context,
          apiErrorText(AppLocalizations.of(context), e),
          kind: SnackKind.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final counselors = ref.watch(counselorsProvider);
    final consents = ref.watch(consentsProvider);
    if (counselors.hasError || consents.hasError) {
      return ErrorView(
        error: counselors.error ?? consents.error!,
        onRetry: () {
          ref.invalidate(counselorsProvider);
          ref.invalidate(consentsProvider);
        },
      );
    }
    final list = counselors.value;
    final on = {
      for (final c in consents.value ?? const <Consent>[])
        if (c.active) c.counselorId,
    };
    if (list == null || !consents.hasValue) {
      return const SizedBox(height: 60, child: LoadingView());
    }
    if (list.isEmpty) {
      return Text(
        l10n.careNoCounselors,
        style: const TextStyle(color: AppColors.textMid),
      );
    }
    return Column(
      children: [
        for (final c in list)
          SwitchListTile(
            key: ValueKey('consent-${c.id}'),
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.teal,
            value: on.contains(c.id),
            title: Text(c.name),
            subtitle: Text(
              on.contains(c.id) ? l10n.consentSharing : l10n.consentNotSharing,
              style: const TextStyle(fontSize: 12),
            ),
            onChanged: (v) => _set(context, ref, c, v),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/date_text.dart';
import '../../../core/theme/app_colors.dart';
import '../data/notifications_api.dart';

/// [forCounselor]: the same kinds read differently for the counselor (a
/// "booked" note means a student sent a request).
String notificationText(
  AppLocalizations l10n,
  String kind, {
  bool forCounselor = false,
}) => switch (kind) {
  'appointment_booked' when forCounselor => l10n.notifNewRequest,
  'appointment_cancelled' when forCounselor => l10n.notifStudentCancelled,
  'consent_given' => l10n.notifConsentGiven,
  'consent_withdrawn' => l10n.notifConsentWithdrawn,
  'appointment_booked' => l10n.notifBooked,
  'appointment_confirmed' => l10n.notifConfirmed,
  'appointment_rejected' => l10n.notifRejected,
  'appointment_cancelled' => l10n.notifCancelled,
  'appointment_completed' => l10n.notifCompleted,
  _ => l10n.notifOther,
};

/// The bell in the header, with a dot when something is unread.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, this.forCounselor = false});

  final bool forCounselor;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _NotificationList(forCounselor: forCounselor),
    );
    try {
      await ref.read(notificationsApiProvider).readAll();
    } catch (_) {
      // Marking as read is not important enough to bother the student.
    }
    ref.invalidate(notificationsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final unread =
        ref.watch(notificationsProvider).value?.any((n) => !n.isRead) ?? false;
    return IconButton(
      key: const ValueKey('notifications'),
      tooltip: l10n.notifTitle,
      onPressed: () => _open(context, ref),
      style: IconButton.styleFrom(backgroundColor: Colors.white.withAlpha(26)),
      icon: Badge(
        isLabelVisible: unread,
        smallSize: 8,
        backgroundColor: AppColors.red,
        child: const Icon(Icons.notifications_outlined, color: Colors.white),
      ),
    );
  }
}

class _NotificationList extends ConsumerWidget {
  const _NotificationList({required this.forCounselor});

  final bool forCounselor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(notificationsProvider).value ?? const [];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              l10n.notifTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (list.isEmpty)
              Text(
                l10n.notifEmpty,
                style: const TextStyle(color: AppColors.textMid),
              ),
            for (final n in list)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  n.isRead
                      ? Icons.notifications_none_rounded
                      : Icons.notifications_active_rounded,
                  color: AppColors.teal,
                ),
                title: Text(
                  notificationText(l10n, n.kind, forCounselor: forCounselor),
                ),
                subtitle: Text(dateTimeText(context, n.createdAt)),
              ),
          ],
        ),
      ),
    );
  }
}

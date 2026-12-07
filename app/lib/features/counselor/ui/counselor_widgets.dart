import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/date_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../data/counselor_api.dart';

String sessionTypeText(AppLocalizations l10n, String type) => switch (type) {
  'video' => l10n.sessionVideo,
  'voice' => l10n.sessionVoice,
  'chat' => l10n.sessionChat,
  _ => l10n.sessionInPerson,
};

IconData sessionTypeIcon(String type) => switch (type) {
  'video' => Icons.videocam_outlined,
  'voice' => Icons.mic_none_rounded,
  'chat' => Icons.chat_bubble_outline_rounded,
  _ => Icons.meeting_room_outlined,
};

String statusText(AppLocalizations l10n, String status) => switch (status) {
  'pending' => l10n.apptPending,
  'confirmed' => l10n.apptConfirmed,
  'rejected' => l10n.apptRejected,
  'cancelled' => l10n.apptCancelled,
  _ => l10n.apptCompleted,
};

/// "Free", or "PKR 1500 · Not paid yet" / "· Paid" (the payment step is M12).
class FeeBadge extends StatelessWidget {
  const FeeBadge({super.key, required this.feePkr, this.paymentStatus});

  final int feePkr;

  /// null on the profile card (no payment there).
  final String? paymentStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final free = feePkr == 0;
    final text = free
        ? l10n.bookFree
        : switch (paymentStatus) {
            null => l10n.bookFeePkr(feePkr),
            'paid' => '${l10n.bookFeePkr(feePkr)} · ${l10n.cPaid}',
            _ => '${l10n.bookFeePkr(feePkr)} · ${l10n.cUnpaid}',
          };
    final (bg, fg) = free || paymentStatus == 'paid'
        ? (AppColors.bgGreen, AppColors.teal)
        : (AppColors.redBg, AppColors.redText);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = switch (status) {
      'pending' => AppColors.amber,
      'confirmed' => AppColors.green,
      'completed' => AppColors.teal,
      _ => AppColors.textGray,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        statusText(l10n, status),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Color.lerp(color, Colors.black, 0.35),
        ),
      ),
    );
  }
}

/// Small number card on the counselor Home tab (Today · Requests · Sharing).
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.bgGreen,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGreen),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.teal, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.textDark,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textMid),
          ),
        ],
      ),
    );
  }
}

/// One booking: student, time, type, fee badge, status, the student's note,
/// and the buttons the caller gives ([actions]).
class SessionCard extends StatelessWidget {
  const SessionCard({super.key, required this.session, this.actions});

  final Session session;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = session;
    final note = s.studentNote;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        key: ValueKey('session-${s.id}'),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.bgGreen,
                  child: Icon(
                    sessionTypeIcon(s.sessionType),
                    color: AppColors.teal,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (s.studentName ?? '').isEmpty
                            ? l10n.cStudent
                            : s.studentName!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        '${dateTimeText(context, s.startsAt)} · '
                        '${sessionTypeText(l10n, s.sessionType)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMid,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusChip(s.status),
                FeeBadge(feePkr: s.feePkr, paymentStatus: s.paymentStatus),
              ],
            ),
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                l10n.cStudentNote(note),
                style: const TextStyle(fontSize: 13, color: AppColors.textDark),
              ),
            ],
            if (actions != null) ...[const SizedBox(height: 10), actions!],
          ],
        ),
      ),
    );
  }
}

/// A light box with a message, inside a section (nothing to show yet).
class EmptyBox extends StatelessWidget {
  const EmptyBox(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Text(
        message,
        style: const TextStyle(fontSize: 13, color: AppColors.textMid),
      ),
    );
  }
}

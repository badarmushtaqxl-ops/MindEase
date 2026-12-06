import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../data/appointments_api.dart';

String sessionLabel(AppLocalizations l10n, SessionType t) => switch (t) {
  SessionType.video => l10n.sessionVideo,
  SessionType.voice => l10n.sessionVoice,
  SessionType.chat => l10n.sessionChat,
  SessionType.inPerson => l10n.sessionInPerson,
};

IconData sessionIcon(SessionType t) => switch (t) {
  SessionType.video => Icons.videocam_outlined,
  SessionType.voice => Icons.mic_none_rounded,
  SessionType.chat => Icons.chat_bubble_outline_rounded,
  SessionType.inPerson => Icons.meeting_room_outlined,
};

String feeLabel(AppLocalizations l10n, int fee) =>
    fee == 0 ? l10n.bookFree : l10n.bookFeePkr(fee);

String statusLabel(AppLocalizations l10n, String status) => switch (status) {
  'pending' => l10n.apptPending,
  'confirmed' => l10n.apptConfirmed,
  'rejected' => l10n.apptRejected,
  'cancelled' => l10n.apptCancelled,
  'completed' => l10n.apptCompleted,
  _ => status,
};

Color statusColor(String status) => switch (status) {
  'confirmed' => AppColors.green,
  'pending' => AppColors.levelModerate,
  'completed' => AppColors.blue,
  _ => AppColors.textGray,
};

/// Small rounded label ("Free", "Confirmed").
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.teal});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

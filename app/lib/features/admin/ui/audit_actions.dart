import 'package:flutter/material.dart';

import '../data/admin_api.dart';
import 'admin_widgets.dart' show Tone;

/// How each audit action looks in the portal: its words, icon and colour.
/// The codes come from app.account_events and the admin's content actions
/// (migration 0021, app.admin_audit).
typedef AuditLook = ({String label, IconData icon, Tone tone});

const auditActions = <String, AuditLook>{
  'sign_up': (
    label: 'Signed up',
    icon: Icons.person_add_alt_1_outlined,
    tone: Tone.info,
  ),
  'email_confirmed': (
    label: 'Email confirmed',
    icon: Icons.mark_email_read_outlined,
    tone: Tone.success,
  ),
  'login': (label: 'Logged in', icon: Icons.login_rounded, tone: Tone.success),
  'logout': (
    label: 'Logged out',
    icon: Icons.logout_rounded,
    tone: Tone.neutral,
  ),
  'logout_everywhere': (
    label: 'Signed out everywhere',
    icon: Icons.devices_other_rounded,
    tone: Tone.neutral,
  ),
  'password_reset_requested': (
    label: 'Password reset asked',
    icon: Icons.mail_lock_outlined,
    tone: Tone.warning,
  ),
  'password_reset_sent': (
    label: 'Reset email sent by admin',
    icon: Icons.forward_to_inbox_outlined,
    tone: Tone.warning,
  ),
  'password_changed': (
    label: 'Password changed',
    icon: Icons.lock_reset_rounded,
    tone: Tone.warning,
  ),
  'profile_updated': (
    label: 'Profile updated',
    icon: Icons.edit_outlined,
    tone: Tone.info,
  ),
  'role_changed': (
    label: 'Role changed',
    icon: Icons.swap_horiz_rounded,
    tone: Tone.warning,
  ),
  'account_disabled': (
    label: 'Account disabled',
    icon: Icons.block_rounded,
    tone: Tone.danger,
  ),
  'account_enabled': (
    label: 'Account enabled',
    icon: Icons.check_circle_outline_rounded,
    tone: Tone.success,
  ),
  'counselor_approved': (
    label: 'Counsellor approved',
    icon: Icons.verified_outlined,
    tone: Tone.success,
  ),
  'counselor_unapproved': (
    label: 'Approval removed',
    icon: Icons.remove_moderator_outlined,
    tone: Tone.warning,
  ),
  'counselor_rejected': (
    label: 'Counsellor rejected',
    icon: Icons.person_off_outlined,
    tone: Tone.danger,
  ),
  'content_added': (
    label: 'Content added',
    icon: Icons.library_add_outlined,
    tone: Tone.info,
  ),
  'content_edited': (
    label: 'Content edited',
    icon: Icons.edit_note_rounded,
    tone: Tone.info,
  ),
  'content_hidden': (
    label: 'Content hidden',
    icon: Icons.visibility_off_outlined,
    tone: Tone.neutral,
  ),
  'content_picture_changed': (
    label: 'Content picture changed',
    icon: Icons.image_outlined,
    tone: Tone.info,
  ),
  'content_picture_removed': (
    label: 'Content picture removed',
    icon: Icons.hide_image_outlined,
    tone: Tone.neutral,
  ),
  'report_hide': (
    label: 'Reported post hidden',
    icon: Icons.flag_outlined,
    tone: Tone.danger,
  ),
  'report_restore': (
    label: 'Reported post restored',
    icon: Icons.outlined_flag_rounded,
    tone: Tone.success,
  ),
};

/// The actions offered in the filter (in this order).
const auditFilterActions = [
  'sign_up',
  'email_confirmed',
  'login',
  'logout',
  'logout_everywhere',
  'password_reset_requested',
  'password_reset_sent',
  'password_changed',
  'profile_updated',
  'role_changed',
  'account_disabled',
  'account_enabled',
  'counselor_approved',
  'counselor_rejected',
  'content_added',
  'content_edited',
  'content_hidden',
];

AuditLook auditLook(String action) =>
    auditActions[action] ??
    (label: _humanize(action), icon: Icons.history_rounded, tone: Tone.neutral);

String _humanize(String code) {
  final s = code.replaceAll('_', ' ').trim();
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

const _fieldNames = {
  'full_name': 'name',
  'age': 'age',
  'department': 'department',
};

String _role(Object? r) => switch ('$r') {
  'counselor' => 'counsellor',
  final s => s,
};

/// The "Details" column in plain words (never values a user typed).
String auditDetails(AuditItem a) {
  final d = a.details;
  if (a.action == 'role_changed' && d['from'] != null) {
    return '${_role(d['from'])} → ${_role(d['to'])}';
  }
  final fields = d['fields'];
  if (fields is List && fields.isNotEmpty) {
    return 'Changed: ${fields.map((f) => _fieldNames['$f'] ?? '$f').join(', ')}';
  }
  if (a.action == 'sign_up' && d['role'] != null) {
    return 'as ${_role(d['role'])}';
  }
  return '';
}

/// "Student", "Counsellor", "Admin".
String roleLabel(String? role) => switch (role) {
  'counselor' => 'Counsellor',
  'admin' => 'Admin',
  'student' => 'Student',
  'system' => 'System',
  _ => '—',
};

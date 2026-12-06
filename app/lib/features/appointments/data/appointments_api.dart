import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';

/// video / voice / chat / in_person
enum SessionType {
  video('video'),
  voice('voice'),
  chat('chat'),
  inPerson('in_person');

  const SessionType(this.api);

  final String api;

  static SessionType parse(Object? v) =>
      SessionType.values.firstWhere((t) => t.api == '$v');
}

/// A verified counselor a student can book (M9).
class Counselor {
  const Counselor({
    required this.id,
    required this.name,
    required this.title,
    required this.specialization,
    required this.bio,
    required this.feePkr,
    required this.sessionTypes,
    required this.languages,
  });

  factory Counselor.fromJson(Map<String, dynamic> j) => Counselor(
    id: '${j['user_id']}',
    name: '${j['name']}',
    title: '${j['title'] ?? ''}',
    specialization: '${j['specialization'] ?? ''}',
    bio: '${j['bio'] ?? ''}',
    feePkr: (j['fee_pkr'] as num?)?.toInt() ?? 0,
    sessionTypes: [
      for (final t in (j['session_types'] as List?) ?? const [])
        SessionType.parse(t),
    ],
    languages: [for (final l in (j['languages'] as List?) ?? const []) '$l'],
  );

  final String id;
  final String name;
  final String title;
  final String specialization;
  final String bio;

  /// 0 = free.
  final int feePkr;
  final List<SessionType> sessionTypes;
  final List<String> languages;
}

/// pending / confirmed / rejected / cancelled / completed
class Appointment {
  const Appointment({
    required this.id,
    required this.counselorId,
    required this.counselorName,
    required this.startsAt,
    required this.durationMin,
    required this.sessionType,
    required this.feePkr,
    required this.paymentStatus,
    required this.status,
    this.meetingLink,
  });

  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
    id: '${j['id']}',
    counselorId: '${j['counselor_id']}',
    counselorName: j['counselor_name'] as String?,
    startsAt: DateTime.parse(j['starts_at'] as String).toLocal(),
    durationMin: (j['duration_min'] as num?)?.toInt() ?? 45,
    sessionType: SessionType.parse(j['session_type']),
    feePkr: (j['fee_pkr'] as num?)?.toInt() ?? 0,
    paymentStatus: '${j['payment_status']}',
    status: '${j['status']}',
    meetingLink: j['meeting_link'] as String?,
  );

  final String id;
  final String counselorId;
  final String? counselorName;
  final DateTime startsAt;
  final int durationMin;
  final SessionType sessionType;
  final int feePkr;
  final String paymentStatus;
  final String status;
  final String? meetingLink;

  bool get isOpen => status == 'pending' || status == 'confirmed';
}

/// A student's sharing consent for one counselor (rule 13).
class Consent {
  const Consent({required this.counselorId, required this.active});

  factory Consent.fromJson(Map<String, dynamic> j) =>
      Consent(counselorId: '${j['counselor_id']}', active: j['active'] == true);

  final String counselorId;
  final bool active;
}

/// "2026-12-08T10:30:00+05:00": the local time WITH its offset (the backend
/// refuses a time without a zone).
String withOffset(DateTime local) {
  String two(int n) => n.abs().toString().padLeft(2, '0');
  final o = local.timeZoneOffset;
  final sign = o.isNegative ? '-' : '+';
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-'
      '${two(local.day)}T${two(local.hour)}:${two(local.minute)}:00'
      '$sign${two(o.inHours)}:${two(o.inMinutes % 60)}';
}

class AppointmentsApi {
  const AppointmentsApi(this._api);

  final ApiClient _api;

  static List<Map<String, dynamic>> _list(Object? data) => [
    for (final j in data as List) Map<String, dynamic>.from(j as Map),
  ];

  Future<List<Counselor>> counselors() async => [
    for (final j in _list(await _api.get('/api/v1/counselors')))
      Counselor.fromJson(j),
  ];

  Future<List<Appointment>> mine() async => [
    for (final j in _list(await _api.get('/api/v1/appointments')))
      Appointment.fromJson(j),
  ];

  Future<Appointment> book({
    required String counselorId,
    required DateTime startsAt,
    required SessionType type,
    String? note,
  }) async => Appointment.fromJson(
    Map<String, dynamic>.from(
      await _api.post(
        '/api/v1/appointments',
        body: {
          'counselor_id': counselorId,
          'starts_at': withOffset(startsAt),
          'session_type': type.api,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      ) as Map,
    ),
  );

  Future<void> cancel(String id) =>
      _api.post('/api/v1/appointments/$id/cancel');

  Future<List<Consent>> consents() async => [
    for (final j in _list(await _api.get('/api/v1/consents')))
      Consent.fromJson(j),
  ];

  Future<void> setConsent(String counselorId, bool active) =>
      _api.put('/api/v1/consents/$counselorId', body: {'active': active});
}

final appointmentsApiProvider = Provider<AppointmentsApi>(
  (ref) => AppointmentsApi(ref.watch(apiClientProvider)),
);

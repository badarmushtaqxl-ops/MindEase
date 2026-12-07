import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/stress_level.dart';
import '../../../core/providers.dart';

/// The counselor's own card (GET /api/v1/counselor/profile). Only the admin
/// sets [verified]; until then the portal shows "waiting for approval".
class CounselorProfile {
  const CounselorProfile({
    required this.title,
    required this.specialization,
    required this.feePkr,
    required this.verified,
  });

  factory CounselorProfile.fromJson(Map<String, dynamic> j) => CounselorProfile(
    title: '${j['title'] ?? ''}',
    specialization: '${j['specialization'] ?? ''}',
    feePkr: (j['fee_pkr'] as num?)?.toInt() ?? 0,
    verified: j['verified'] == true,
  );

  final String title;
  final String specialization;

  /// 0 = free.
  final int feePkr;
  final bool verified;
}

/// The counselor's gate: verified → portal; anything else → waiting screen.
sealed class PortalAccess {
  const PortalAccess();
}

class PortalOpen extends PortalAccess {
  const PortalOpen(this.profile);
  final CounselorProfile profile;
}

/// Not verified yet. [profile] is null when the card was never filled in.
class PortalWaiting extends PortalAccess {
  const PortalWaiting(this.profile);
  final CounselorProfile? profile;
}

/// One booking, as the counselor sees it.
class Session {
  const Session({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.startsAt,
    required this.durationMin,
    required this.sessionType,
    required this.feePkr,
    required this.paymentStatus,
    required this.status,
    this.studentNote,
    this.meetingLink,
  });

  factory Session.fromJson(Map<String, dynamic> j) => Session(
    id: '${j['id']}',
    studentId: '${j['student_id']}',
    studentName: j['student_name'] as String?,
    startsAt: DateTime.parse(j['starts_at'] as String).toLocal(),
    durationMin: (j['duration_min'] as num?)?.toInt() ?? 45,
    sessionType: '${j['session_type']}',
    feePkr: (j['fee_pkr'] as num?)?.toInt() ?? 0,
    paymentStatus: '${j['payment_status']}',
    status: '${j['status']}',
    studentNote: j['student_note'] as String?,
    meetingLink: j['meeting_link'] as String?,
  );

  final String id;
  final String studentId;
  final String? studentName;
  final DateTime startsAt;
  final int durationMin;

  /// video / voice / chat / in_person
  final String sessionType;
  final int feePkr;

  /// not_needed / unpaid / paid (M12 sets paid)
  final String paymentStatus;

  /// pending / confirmed / rejected / cancelled / completed
  final String status;
  final String? studentNote;
  final String? meetingLink;

  DateTime get endsAt => startsAt.add(Duration(minutes: durationMin));
}

/// A student who shares their records with me now (consent active, rule 13).
class SharedStudent {
  const SharedStudent({
    required this.id,
    required this.name,
    required this.sharingSince,
  });

  factory SharedStudent.fromJson(Map<String, dynamic> j) => SharedStudent(
    id: '${j['student_id']}',
    name: '${j['name']}',
    sharingSince: DateTime.parse(j['sharing_since'] as String).toLocal(),
  );

  final String id;
  final String name;
  final DateTime sharingSince;
}

/// ONE day of a shared student's results: the level and the final score
/// only. The backend sends more (part scores, weights); the portal keeps
/// only what a counselor is meant to see here. Diary and chat are never
/// sent to a counselor at all.
class LevelPoint {
  const LevelPoint({
    required this.day,
    required this.finalScore,
    required this.level,
  });

  final DateTime day;
  final double finalScore;
  final StressLevel level;
}

/// A private note: readable only by the counselor who wrote it (rule 15).
class SessionNote {
  const SessionNote({
    required this.id,
    required this.studentId,
    required this.body,
    required this.updatedAt,
    this.appointmentId,
  });

  factory SessionNote.fromJson(Map<String, dynamic> j) => SessionNote(
    id: '${j['id']}',
    studentId: '${j['student_id']}',
    appointmentId: j['appointment_id'] as String?,
    body: '${j['body']}',
    updatedAt: DateTime.parse(j['updated_at'] as String).toLocal(),
  );

  final String id;
  final String studentId;
  final String? appointmentId;
  final String body;
  final DateTime updatedAt;
}

/// The results come newest first and may hold several attempts of one day:
/// the newest attempt of a day is that day's check-in (rule 21b).
List<LevelPoint> dailyLevels(List<Map<String, dynamic>> results) {
  final seen = <String>{};
  final out = <LevelPoint>[];
  for (final r in results) {
    final day = '${r['checkin_date']}';
    if (!seen.add(day)) continue;
    out.add(
      LevelPoint(
        day: DateTime.parse(day),
        finalScore: (r['final_score'] as num).toDouble(),
        level: StressLevel.parse(r['level']),
      ),
    );
  }
  out.sort((a, b) => a.day.compareTo(b.day));
  return out;
}

class CounselorApi {
  const CounselorApi(this._api);

  final ApiClient _api;

  static List<Map<String, dynamic>> _list(Object? data) => [
    for (final j in data as List) Map<String, dynamic>.from(j as Map),
  ];

  Future<PortalAccess> access() async {
    try {
      final p = CounselorProfile.fromJson(
        Map<String, dynamic>.from(
          await _api.get('/api/v1/counselor/profile') as Map,
        ),
      );
      return p.verified ? PortalOpen(p) : PortalWaiting(p);
    } on ApiException catch (e) {
      if (e.code == 'counselor_profile_missing') {
        return const PortalWaiting(null);
      }
      rethrow;
    }
  }

  Future<List<Session>> sessions() async => [
    for (final j in _list(await _api.get('/api/v1/appointments')))
      Session.fromJson(j),
  ];

  /// [meetingLink]: optional, https only (the backend checks again).
  Future<void> accept(String id, {String? meetingLink}) => _api.post(
    '/api/v1/appointments/$id/accept',
    body: {
      if (meetingLink != null && meetingLink.trim().isNotEmpty)
        'meeting_link': meetingLink.trim(),
    },
  );

  Future<void> reject(String id) =>
      _api.post('/api/v1/appointments/$id/reject');

  Future<void> complete(String id) =>
      _api.post('/api/v1/appointments/$id/complete');

  Future<List<SharedStudent>> students() async => [
    for (final j in _list(await _api.get('/api/v1/counselor/students')))
      SharedStudent.fromJson(j),
  ];

  Future<List<LevelPoint>> levels(String studentId) async => dailyLevels(
    _list(await _api.get('/api/v1/counselor/students/$studentId/results')),
  );

  Future<List<SessionNote>> notes() async => [
    for (final j in _list(await _api.get('/api/v1/counselor/notes')))
      SessionNote.fromJson(j),
  ];

  Future<void> addNote({
    required String studentId,
    required String body,
    String? appointmentId,
  }) => _api.post(
    '/api/v1/counselor/notes',
    body: {
      'student_id': studentId,
      'appointment_id': ?appointmentId,
      'body': body.trim(),
    },
  );

  Future<void> editNote(String id, String body) =>
      _api.put('/api/v1/counselor/notes/$id', body: {'body': body.trim()});

  Future<void> deleteNote(String id) =>
      _api.delete('/api/v1/counselor/notes/$id');
}

final counselorApiProvider = Provider<CounselorApi>(
  (ref) => CounselorApi(ref.watch(apiClientProvider)),
);

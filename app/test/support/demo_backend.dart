import 'dart:convert';
import 'dart:io';

import 'package:mindease/core/l10n/day_key.dart';

import 'fake_api_client.dart';

String _day(int ago) => dayKey(today().subtract(Duration(days: ago)));

Map<String, Object?> _habit(
  int ago,
  double? sleep,
  double? screen,
  int? steps,
) => {
  'log_date': _day(ago),
  'sleep_hours': sleep,
  'screen_hours': screen,
  'steps': steps,
  'source': 'manual',
  'parts': {
    if (sleep != null) 'sleep': 40.0,
    if (screen != null) 'screen': 55.0,
    if (steps != null) 'steps': 30.0,
  },
  'h_score': 41.67,
};

Map<String, Object?> _point(int ago, double score, String level) => {
  'checkin_date': _day(ago),
  'result_id': 'r-$ago',
  'final_score': score,
  'level': level,
};

Map<String, Object?> combined(
  String resultId,
  double score,
  String level, {
  double? d = 64,
  double? h = 41.67,
}) => {
  'result_id': resultId,
  'assessment_id': 'a-1',
  'checkin_date': _day(0),
  'q_score': 72.5,
  'd_score': d,
  'h_score': h,
  'habit_parts': {'sleep': 40.0},
  'weights_used': {
    'q': d == null && h == null
        ? 1.0
        : (d == null ? 0.714 : (h == null ? 0.625 : 0.5)),
    'd': d == null ? 0.0 : (h == null ? 0.375 : 0.3),
    'h': h == null ? 0.0 : (d == null ? 0.286 : 0.2),
  },
  'final_score': score,
  'level': level,
  'scoring_version': 'combine-v1',
  'created_at': '2026-12-07T10:00:00Z',
};

/// The saved M5 explanation (same file the M5 card tests use).
Object? explanationJson() => jsonDecode(
  File('test/fixtures/explanation_sample.json').readAsStringSync(),
);

Map<String, Object?> contentItem(
  String id,
  String type,
  String en, {
  bool fav = false,
  String? url,
  String? appRoute,
  double? avg,
}) => {
  'id': id,
  'slug': 'item-$id',
  'type': type,
  'title': {'en': en, 'ur': 'اردو: $en', 'ur_latn': 'Roman: $en'},
  'description': {'en': 'A short calm activity for busy students.'},
  'body': {'en': 'Step 1. Sit comfortably.\nStep 2. Breathe slowly.'},
  'url': url,
  'app_route': appRoute,
  'duration_minutes': 5,
  'tags': <String>[],
  'target_levels': ['moderate', 'high'],
  'topics': ['studies'],
  'is_active': true,
  'is_favourite': fav,
  'avg_improvement': avg,
};

final _c1 = contentItem(
  'c1',
  'exercise',
  '4-7-8 breathing',
  appRoute: 'breathing-478',
  avg: 2.4,
);
final _c2 = contentItem(
  'c2',
  'article',
  'Exam week plan',
  url: 'https://example.org/plan',
);
final _c3 = contentItem(
  'c3',
  'music',
  'Rain sounds',
  fav: true,
  url: 'https://example.org/rain',
);

Map<String, Object?> counselor(
  String id,
  String name,
  int fee,
  List<String> types,
) => {
  'user_id': id,
  'name': name,
  'title': 'Campus counselor',
  'specialization': 'Exam stress',
  'bio': '',
  'fee_pkr': fee,
  'session_types': types,
  'languages': ['en', 'ur'],
};

Map<String, Object?> appointment(
  String id,
  String status, {
  String? link,
  int fee = 0,
  DateTime? startsAt,
  String? note,
}) => {
  'id': id,
  'student_id': 'u-1',
  'counselor_id': 'k1',
  'student_name': 'Demo Student',
  'counselor_name': 'Dr. Demo Counselor',
  'starts_at': (startsAt ?? today().add(const Duration(days: 1, hours: 10)))
      .toUtc()
      .toIso8601String(),
  'duration_min': 45,
  'session_type': 'video',
  'fee_pkr': fee,
  'payment_status': fee == 0 ? 'not_needed' : 'unpaid',
  'status': status,
  'student_note': note,
  'meeting_link': link,
  'created_at': '2026-12-06T10:00:00Z',
};

/// Made-up data for every screen (no real student data, rule 24).
Map<String, Object?> demoRoutes() => {
  'GET /api/v1/habits?days=7': [
    _habit(0, 6.5, 5.25, 4200),
    _habit(1, 7.0, null, 8000),
    _habit(3, 5.0, 8.0, null),
  ],
  'PUT /api/v1/habits/${_day(0)}': (Object? body) => {
    ..._habit(0, 6.5, 5.25, 4200),
    ...Map<String, Object?>.of((body! as Map).cast<String, Object?>())
      ..remove('source'),
  },
  'GET /api/v1/trends?days=7': {
    'days': 7,
    'points': [
      _point(5, 48.5, 'moderate'),
      _point(4, 52, 'moderate'),
      _point(1, 71.25, 'high'),
      _point(0, 69.75, 'high'),
    ],
    'average': 60.38,
  },
  'GET /api/v1/trends?days=30': {
    'days': 30,
    'points': [
      _point(20, 30, 'low'),
      _point(5, 48.5, 'moderate'),
      _point(0, 69.75, 'high'),
    ],
    'average': 49.42,
  },
  'GET /api/v1/notifications': [
    {
      'id': 'n1',
      'kind': 'appointment_confirmed',
      'data': <String, Object?>{},
      'is_read': false,
      'created_at': '2026-12-06T10:00:00Z',
    },
  ],
  'POST /api/v1/notifications/read-all': {'updated': 1},
  'GET /api/v1/content': [_c1, _c2, _c3],
  'GET /api/v1/content?favourites=true': [_c3],
  'GET /api/v1/content?type=article': [_c2],
  'GET /api/v1/content/c1': _c1,
  'GET /api/v1/content/c2': _c2,
  'GET /api/v1/content/c3': _c3,
  'PUT /api/v1/content/c2/favourite': {..._c2, 'is_favourite': true},
  'DELETE /api/v1/content/c3/favourite': null,
  'POST /api/v1/content/c2/rating': (Object? b) => {
    'id': 'rt1',
    ...(b! as Map).cast<String, Object?>(),
    'improvement': 0,
  },
  'POST /api/v1/breathing/rating': (Object? b) => {
    'id': 'rt2',
    ...(b! as Map).cast<String, Object?>(),
    'improvement': 0,
  },
  'GET /api/v1/content/suggestions': {
    'level': 'high',
    'topics': ['studies'],
    'items': [
      {'item': _c2, 'reason': 'topic', 'topic': 'studies'},
      {'item': _c1, 'reason': 'level', 'topic': null},
    ],
  },
  'GET /api/v1/counselors': [
    counselor('k1', 'Dr. Demo Counselor', 0, ['video', 'chat']),
    counselor('k2', 'Ms. Sample Advisor', 1500, ['in_person', 'voice']),
  ],
  'GET /api/v1/appointments': [
    appointment('ap1', 'pending', fee: 1500),
    appointment('ap2', 'confirmed', link: 'https://meet.jit.si/demo-room'),
    appointment('ap3', 'cancelled'),
  ],
  'POST /api/v1/appointments': (Object? b) => {
    ...appointment('ap9', 'pending'),
    'counselor_id': (b! as Map)['counselor_id'],
  },
  'POST /api/v1/appointments/ap1/cancel': appointment('ap1', 'cancelled'),
  'GET /api/v1/consents': [
    {
      'counselor_id': 'k1',
      'counselor_name': 'Dr. Demo Counselor',
      'active': true,
      'granted_at': '2026-12-01T10:00:00Z',
      'withdrawn_at': null,
    },
  ],
  'PUT /api/v1/consents/k1': {'counselor_id': 'k1', 'active': false},
  'PUT /api/v1/consents/k2': {'counselor_id': 'k2', 'active': true},
  'POST /api/v1/checkins/a-1/result': combined('r-1', 69.75, 'high'),
  'GET /api/v1/results/r-0': combined('r-0', 52, 'moderate', h: null),
  'GET /api/v1/results/r-1/explanation': explanationJson(),
  'GET /api/v1/results/r-0/explanation': explanationJson(),
};

/// One row of GET /counselor/students/{id}/results ([ago] days back).
Map<String, Object?> sharedResult(
  int ago,
  double score,
  String level, {
  String createdAt = '2026-12-07T10:00:00Z',
}) => {
  ...combined('r-s$ago-$createdAt', score, level),
  'checkin_date': _day(ago),
  'created_at': createdAt,
};

/// The counselor portal's made-up data (a verified counselor).
Map<String, Object?> counselorDemoRoutes() => {
  'GET /api/v1/counselor/profile': {
    'user_id': 'c1',
    'title': 'Clinical Psychologist',
    'specialization': 'Exam stress',
    'bio': '',
    'fee_pkr': 1500,
    'session_types': ['video', 'chat'],
    'languages': ['en', 'ur'],
    'verified': true,
  },
  'GET /api/v1/counselor/students': [
    {
      'student_id': 'u-1',
      'name': 'Demo Student',
      'sharing_since': '2026-12-01T09:00:00Z',
    },
  ],
  'GET /api/v1/counselor/students/u-1/results': [
    // Newest first, two attempts today: the newer one is the day's result.
    sharedResult(0, 69.75, 'high', createdAt: '2026-12-07T15:00:00Z'),
    sharedResult(0, 40, 'moderate', createdAt: '2026-12-07T09:00:00Z'),
    sharedResult(1, 52, 'moderate'),
    sharedResult(3, 30, 'low'),
  ],
  'GET /api/v1/counselor/notes': [
    {
      'id': 'n1',
      'student_id': 'u-1',
      'appointment_id': null,
      'body': 'Made-up note: talked about an exam timetable.',
      'created_at': '2026-12-06T10:00:00Z',
      'updated_at': '2026-12-06T10:00:00Z',
    },
  ],
};

RoutedApiClient demoBackend([Map<String, Object?>? extra]) =>
    RoutedApiClient({...demoRoutes(), ...counselorDemoRoutes(), ...?extra});

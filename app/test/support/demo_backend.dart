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
  'POST /api/v1/checkins/a-1/result': combined('r-1', 69.75, 'high'),
  'GET /api/v1/results/r-0': combined('r-0', 52, 'moderate', h: null),
  'GET /api/v1/results/r-1/explanation': explanationJson(),
  'GET /api/v1/results/r-0/explanation': explanationJson(),
};

RoutedApiClient demoBackend([Map<String, Object?>? extra]) =>
    RoutedApiClient({...demoRoutes(), ...?extra});

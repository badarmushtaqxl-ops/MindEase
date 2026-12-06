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
};

RoutedApiClient demoBackend([Map<String, Object?>? extra]) =>
    RoutedApiClient({...demoRoutes(), ...?extra});

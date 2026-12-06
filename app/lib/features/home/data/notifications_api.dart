import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: '${j['id']}',
    kind: '${j['kind']}',
    isRead: j['is_read'] == true,
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
  );

  final String id;

  /// appointment_booked / _confirmed / _rejected / _cancelled / _completed
  final String kind;
  final bool isRead;
  final DateTime createdAt;
}

class NotificationsApi {
  const NotificationsApi(this._api);

  final ApiClient _api;

  Future<List<AppNotification>> list() async => [
    for (final j in await _api.get('/api/v1/notifications') as List)
      AppNotification.fromJson(Map<String, dynamic>.from(j as Map)),
  ];

  Future<void> readAll() => _api.post('/api/v1/notifications/read-all');
}

final notificationsApiProvider = Provider<NotificationsApi>(
  (ref) => NotificationsApi(ref.watch(apiClientProvider)),
);

final notificationsProvider = FutureProvider.autoDispose<List<AppNotification>>(
  (ref) => ref.watch(notificationsApiProvider).list(),
);

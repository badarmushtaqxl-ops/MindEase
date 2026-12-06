import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';

/// The six kinds of library items (backend ContentType).
enum ContentType { exercise, article, story, music, video, recitation }

Map<String, String> _texts(Object? m) => {
  for (final e in ((m as Map?) ?? const {}).entries) '${e.key}': '${e.value}',
};

/// One library item (M6). Texts are {"en", "ur", "ur_latn"}; English always.
class ContentItem {
  const ContentItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.body,
    required this.durationMinutes,
    this.url,
    this.appRoute,
    this.isFavourite = false,
    this.avgImprovement,
  });

  factory ContentItem.fromJson(Map<String, dynamic> j) => ContentItem(
    id: '${j['id']}',
    type: ContentType.values.byName(j['type'] as String),
    title: _texts(j['title']),
    description: _texts(j['description']),
    body: _texts(j['body']),
    url: j['url'] as String?,
    appRoute: j['app_route'] as String?,
    durationMinutes: (j['duration_minutes'] as num?)?.toInt() ?? 5,
    isFavourite: j['is_favourite'] == true,
    avgImprovement: (j['avg_improvement'] as num?)?.toDouble(),
  );

  final String id;
  final ContentType type;
  final Map<String, String> title;
  final Map<String, String> description;
  final Map<String, String> body;
  final String? url;

  /// An in-app screen, e.g. "breathing-478".
  final String? appRoute;
  final int durationMinutes;
  final bool isFavourite;

  /// Average "before − after" rating; null below 5 ratings (backend rule).
  final double? avgImprovement;

  ContentItem withFavourite(bool v) => ContentItem(
    id: id,
    type: type,
    title: title,
    description: description,
    body: body,
    url: url,
    appRoute: appRoute,
    durationMinutes: durationMinutes,
    isFavourite: v,
    avgImprovement: avgImprovement,
  );
}

/// Why an item is suggested: the latest level, a diary topic, or general.
class Suggestion {
  const Suggestion({required this.item, required this.reason, this.topic});

  factory Suggestion.fromJson(Map<String, dynamic> j) => Suggestion(
    item: ContentItem.fromJson(Map<String, dynamic>.from(j['item'] as Map)),
    reason: '${j['reason']}',
    topic: j['topic'] as String?,
  );

  final ContentItem item;

  /// level / topic / general
  final String reason;
  final String? topic;
}

class RatingResult {
  const RatingResult({required this.before, required this.after});

  factory RatingResult.fromJson(Map<String, dynamic> j) =>
      RatingResult(before: j['before'] as int, after: j['after'] as int);

  final int before;
  final int after;
}

class ContentApi {
  const ContentApi(this._api);

  final ApiClient _api;

  Future<List<ContentItem>> list({
    ContentType? type,
    bool favourites = false,
    String? query,
  }) async {
    final data = await _api.get(
      '/api/v1/content',
      query: {
        'type': ?type?.name,
        if (favourites) 'favourites': true,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return [
      for (final j in data as List)
        ContentItem.fromJson(Map<String, dynamic>.from(j as Map)),
    ];
  }

  Future<ContentItem> get(String id) async => ContentItem.fromJson(
    Map<String, dynamic>.from(await _api.get('/api/v1/content/$id') as Map),
  );

  Future<List<Suggestion>> suggestions() async {
    final data = Map<String, dynamic>.from(
      await _api.get('/api/v1/content/suggestions') as Map,
    );
    return [
      for (final j in data['items'] as List)
        Suggestion.fromJson(Map<String, dynamic>.from(j as Map)),
    ];
  }

  Future<void> setFavourite(String id, bool on) => on
      ? _api.put('/api/v1/content/$id/favourite')
      : _api.delete('/api/v1/content/$id/favourite');

  /// How stressed before and after (1 calm … 10 very).
  Future<RatingResult> rate(String id, int before, int after) async =>
      RatingResult.fromJson(
        Map<String, dynamic>.from(
          await _api.post(
            '/api/v1/content/$id/rating',
            body: {'before': before, 'after': after},
          ) as Map,
        ),
      );

  Future<RatingResult> rateBreathing(int before, int after) async =>
      RatingResult.fromJson(
        Map<String, dynamic>.from(
          await _api.post(
            '/api/v1/breathing/rating',
            body: {'before': before, 'after': after},
          ) as Map,
        ),
      );
}

final contentApiProvider = Provider<ContentApi>(
  (ref) => ContentApi(ref.watch(apiClientProvider)),
);

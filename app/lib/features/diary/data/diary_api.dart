import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import 'diary_models.dart';

/// M2 API (backend: app/modules/diary/router.py).
class DiaryApi {
  const DiaryApi(this._api);

  final ApiClient _api;

  static const _base = '/api/v1/diary';

  static DiaryEntry _entry(dynamic data) =>
      DiaryEntry.fromJson(Map<String, dynamic>.from(data as Map));

  /// Today's entry, or null.
  Future<DiaryEntry?> today() async {
    final data = Map<String, dynamic>.from(await _api.get(_base) as Map);
    return data['entry'] == null ? null : _entry(data['entry']);
  }

  Future<DiaryEntry> create(String text, DiaryLanguage language) async =>
      _entry(
        await _api.post(
          _base,
          body: {'text': text, 'language': language.apiCode},
        ),
      );

  Future<DiaryEntry> update(
    String id,
    String text,
    DiaryLanguage language,
  ) async => _entry(
    await _api.put(
      '$_base/$id',
      body: {'text': text, 'language': language.apiCode},
    ),
  );
}

final diaryApiProvider = Provider<DiaryApi>(
  (ref) => DiaryApi(ref.watch(apiClientProvider)),
);

final todayDiaryProvider = FutureProvider.autoDispose<DiaryEntry?>(
  (ref) => ref.watch(diaryApiProvider).today(),
);

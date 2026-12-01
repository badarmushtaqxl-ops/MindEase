import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import 'chat_models.dart';

/// M7 API (backend: app/modules/chat/router.py). The AI is called only by the
/// backend; the app never holds a key (rule 8).
class ChatApi {
  const ChatApi(this._api);

  final ApiClient _api;

  static const _base = '/api/v1/chat/sessions';

  static Map<String, dynamic> _map(dynamic d) =>
      Map<String, dynamic>.from(d as Map);

  Future<List<ChatSession>> sessions() async => [
    for (final s in await _api.get(_base) as List)
      ChatSession.fromJson(_map(s)),
  ];

  Future<ChatSession> create({bool useResult = false}) async =>
      ChatSession.fromJson(
        _map(await _api.post(_base, body: {'use_result': useResult})),
      );

  Future<ChatSession> open(String id) async =>
      ChatSession.fromJson(_map(await _api.get('$_base/$id')));

  Future<ChatSession> setUseResult(String id, bool useResult) async =>
      ChatSession.fromJson(
        _map(await _api.patch('$_base/$id', body: {'use_result': useResult})),
      );

  Future<SendResult> send(String id, String text, String language) async =>
      SendResult.fromJson(
        _map(
          await _api.post(
            '$_base/$id/messages',
            body: {'text': text, 'language': language},
          ),
        ),
      );
}

final chatApiProvider = Provider<ChatApi>(
  (ref) => ChatApi(ref.watch(apiClientProvider)),
);

/// The latest chat (history reloads after an app restart), or a new one.
final currentChatProvider = FutureProvider.autoDispose<ChatSession>((
  ref,
) async {
  final api = ref.watch(chatApiProvider);
  final all = await api.sessions();
  return all.isEmpty ? api.create() : api.open(all.first.id);
});

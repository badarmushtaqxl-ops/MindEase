import 'package:dio/dio.dart';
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

  /// [language] is the app's language: only the fallback — the backend
  /// replies in the language and script the message is written in.
  Future<SendResult> send(
    String id,
    String text,
    String language, {
    String source = 'text',
  }) async => SendResult.fromJson(
    _map(
      await _api.post(
        '$_base/$id/messages',
        body: {'text': text, 'language': language, 'source': source},
      ),
    ),
  );

  Future<void> delete(String id) => _api.delete('$_base/$id');

  /// Voice message → editable text (Whisper on our server, like the diary;
  /// the audio is deleted there right after). Nothing is sent to the AI here.
  Future<String> transcribe(String path, String language) async {
    final data = await _api.postForm(
      '/api/v1/chat/voice',
      FormData.fromMap({
        'file': await MultipartFile.fromFile(path, filename: 'voice.m4a'),
        'language': language,
      }),
    );
    return (data as Map)['text'] as String;
  }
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

/// "My chats": every chat of the student, newest first.
final chatListProvider = FutureProvider.autoDispose<List<ChatSession>>(
  (ref) => ref.watch(chatApiProvider).sessions(),
);

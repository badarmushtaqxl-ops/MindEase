import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import 'community_models.dart';

/// M11 API (backend: app/modules/community/router.py).
class CommunityApi {
  const CommunityApi(this._api);

  final ApiClient _api;

  static const _base = '/api/v1/community';

  static Map<String, dynamic> _map(dynamic d) =>
      Map<String, dynamic>.from(d as Map);

  static List<Post> _posts(dynamic d) => [
    for (final p in d as List) Post.fromJson(_map(p)),
  ];

  Future<String> myAlias() async =>
      _map(await _api.get('$_base/me'))['alias'] as String;

  Future<List<Post>> feed({int page = 1}) async =>
      _posts(await _api.get('$_base/posts', query: {'page': page}));

  Future<List<Post>> myPosts() async =>
      _posts(await _api.get('$_base/posts/mine'));

  Future<PostDetail> post(String id) async =>
      PostDetail.fromJson(_map(await _api.get('$_base/posts/$id')));

  Future<WriteResult<Post>> create(String text) async {
    final d = _map(await _api.post('$_base/posts', body: {'text': text}));
    return WriteResult(Post.fromJson(_map(d['post'])), d['show_help'] as bool);
  }

  Future<WriteResult<Post>> edit(String id, String text) async {
    final d = _map(await _api.put('$_base/posts/$id', body: {'text': text}));
    return WriteResult(Post.fromJson(_map(d['post'])), d['show_help'] as bool);
  }

  Future<void> delete(String id) => _api.delete('$_base/posts/$id');

  Future<WriteResult<Reply>> reply(String postId, String text) async {
    final d = _map(
      await _api.post('$_base/posts/$postId/replies', body: {'text': text}),
    );
    return WriteResult(
      Reply.fromJson(_map(d['reply'])),
      d['show_help'] as bool,
    );
  }

  Future<void> deleteReply(String id) => _api.delete('$_base/replies/$id');

  /// Returns (support_count, i_support).
  Future<(int, bool)> setSupport(String postId, bool on) async {
    final path = '$_base/posts/$postId/reaction';
    final d = _map(on ? await _api.put(path) : await _api.delete(path));
    return (d['support_count'] as int, d['i_support'] as bool);
  }

  Future<void> reportPost(String id, ReportReason reason) =>
      _api.post('$_base/posts/$id/report', body: {'reason': reason.apiCode});

  Future<void> reportReply(String id, ReportReason reason) =>
      _api.post('$_base/replies/$id/report', body: {'reason': reason.apiCode});
}

final communityApiProvider = Provider<CommunityApi>(
  (ref) => CommunityApi(ref.watch(apiClientProvider)),
);

final feedProvider = FutureProvider.autoDispose<List<Post>>(
  (ref) => ref.watch(communityApiProvider).feed(),
);

final myPostsProvider = FutureProvider.autoDispose<List<Post>>(
  (ref) => ref.watch(communityApiProvider).myPosts(),
);

final postDetailProvider = FutureProvider.autoDispose
    .family<PostDetail, String>(
      (ref, id) => ref.watch(communityApiProvider).post(id),
    );

final myAliasProvider = FutureProvider.autoDispose<String>(
  (ref) => ref.watch(communityApiProvider).myAlias(),
);

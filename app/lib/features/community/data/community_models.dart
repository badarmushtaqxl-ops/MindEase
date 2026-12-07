/// M11 community models (backend: app/modules/community/schemas.py).
/// The API never sends a real name or a user id — only the anonymous alias.
enum PostStatus {
  published,
  held,
  underReview,
  removed;

  static PostStatus fromApi(String s) => switch (s) {
    'held' => held,
    'under_review' => underReview,
    'removed' => removed,
    _ => published,
  };
}

enum ReportReason {
  unkind('unkind'),
  harmful('harmful'),
  spam('spam'),
  privateInfo('private_info'),
  other('other');

  const ReportReason(this.apiCode);
  final String apiCode;
}

class Post {
  const Post({
    required this.id,
    required this.alias,
    required this.text,
    required this.status,
    required this.createdAt,
    required this.mine,
    required this.supportCount,
    required this.iSupport,
    required this.replyCount,
  });

  factory Post.fromJson(Map<String, dynamic> j) => Post(
    id: j['id'] as String,
    alias: j['alias'] as String,
    text: j['text'] as String,
    status: PostStatus.fromApi(j['status'] as String),
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
    mine: j['mine'] as bool,
    supportCount: j['support_count'] as int,
    iSupport: j['i_support'] as bool,
    replyCount: j['reply_count'] as int,
  );

  final String id;
  final String alias;
  final String text;
  final PostStatus status;
  final DateTime createdAt;
  final bool mine;
  final int supportCount;
  final bool iSupport;
  final int replyCount;

  Post withSupport(int count, bool on) => Post(
    id: id,
    alias: alias,
    text: text,
    status: status,
    createdAt: createdAt,
    mine: mine,
    supportCount: count,
    iSupport: on,
    replyCount: replyCount,
  );
}

class Reply {
  const Reply({
    required this.id,
    required this.alias,
    required this.text,
    required this.status,
    required this.isCounselor,
    required this.mine,
  });

  factory Reply.fromJson(Map<String, dynamic> j) => Reply(
    id: j['id'] as String,
    alias: j['alias'] as String,
    text: j['text'] as String,
    status: PostStatus.fromApi(j['status'] as String),
    isCounselor: j['is_counselor'] as bool,
    mine: j['mine'] as bool,
  );

  final String id;
  final String alias;
  final String text;
  final PostStatus status;
  final bool isCounselor;
  final bool mine;
}

class PostDetail {
  const PostDetail(this.post, this.replies);

  factory PostDetail.fromJson(Map<String, dynamic> j) =>
      PostDetail(Post.fromJson(j), [
        for (final r in (j['replies'] as List))
          Reply.fromJson(Map<String, dynamic>.from(r as Map)),
      ]);

  final Post post;
  final List<Reply> replies;
}

/// Result of writing: [showHelp] = the safety check fired → help sheet first;
/// a new post / reply is then held (not published), an edit is not saved.
class WriteResult<T> {
  const WriteResult(this.item, this.showHelp);
  final T item;
  final bool showHelp;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/features/community/community_routes.dart';
import 'package:mindease/features/community/data/community_api.dart';
import 'package:mindease/features/community/data/community_models.dart';

Post mkPost(
  String id,
  String text, {
  bool mine = false,
  PostStatus status = PostStatus.published,
  String alias = 'Calm Owl 42',
}) => Post(
  id: id,
  alias: alias,
  text: text,
  status: status,
  createdAt: DateTime(2026, 12, 1),
  mine: mine,
  supportCount: 1,
  iSupport: false,
  replyCount: 0,
);

/// Behaves like the backend. Made-up text only.
class FakeCommunityApi implements CommunityApi {
  final posts = <Post>[
    mkPost('p1', 'Exams are close, any tips?', alias: 'Brave Fox 17'),
    mkPost('p2', 'My own post', mine: true),
  ];
  final mine = <Post>[
    mkPost('p2', 'My own post', mine: true),
    mkPost('p3', 'held text', mine: true, status: PostStatus.held),
    mkPost('p4', 'reported', mine: true, status: PostStatus.underReview),
  ];
  final replies = <String, List<Reply>>{
    'p1': [
      const Reply(
        id: 'r1',
        alias: 'Kind Heron 30',
        text: 'Short breaks help.',
        status: PostStatus.published,
        isCounselor: true,
        mine: false,
      ),
    ],
  };
  bool danger = false;
  final reports = <(String, ReportReason)>[];
  final created = <String>[];
  final supports = <(String, bool)>[];

  @override
  Future<String> myAlias() async => 'Calm Owl 42';

  @override
  Future<List<Post>> feed({int page = 1}) async =>
      posts.where((p) => p.status == PostStatus.published).toList();

  @override
  Future<List<Post>> myPosts() async => mine;

  @override
  Future<PostDetail> post(String id) async => PostDetail(
    [...posts, ...mine].firstWhere((p) => p.id == id),
    replies[id] ?? const [],
  );

  @override
  Future<WriteResult<Post>> create(String text) async {
    created.add(text);
    final p = mkPost(
      'n${created.length}',
      text,
      mine: true,
      status: danger ? PostStatus.held : PostStatus.published,
    );
    if (!danger) posts.insert(0, p);
    return WriteResult(p, danger);
  }

  @override
  Future<WriteResult<Post>> edit(String id, String text) async =>
      WriteResult(mkPost(id, text, mine: true), danger);

  @override
  Future<void> delete(String id) async => posts.removeWhere((p) => p.id == id);

  @override
  Future<WriteResult<Reply>> reply(String postId, String text) async =>
      WriteResult(
        Reply(
          id: 'rx',
          alias: 'Calm Owl 42',
          text: text,
          status: danger ? PostStatus.held : PostStatus.published,
          isCounselor: false,
          mine: true,
        ),
        danger,
      );

  @override
  Future<void> deleteReply(String id) async {}

  @override
  Future<(int, bool)> setSupport(String postId, bool on) async {
    supports.add((postId, on));
    return (on ? 2 : 1, on);
  }

  @override
  Future<void> reportPost(String id, ReportReason reason) async {
    reports.add((id, reason));
    posts.removeWhere((p) => p.id == id); // hidden at once
  }

  @override
  Future<void> reportReply(String id, ReportReason reason) async =>
      reports.add((id, reason));
}

Future<void> pumpCommunity(
  WidgetTester tester,
  FakeCommunityApi api, {
  String at = '/community',
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(initialLocation: at, routes: communityRoutes());
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [communityApiProvider.overrideWithValue(api)],
      child: MaterialApp.router(
        theme: AppTheme.light(useGoogleFonts: false),
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('feed shows posts by alias; details show the Counselor label', (
    tester,
  ) async {
    final api = FakeCommunityApi();
    await pumpCommunity(tester, api);
    expect(find.text('Brave Fox 17'), findsOneWidget);
    expect(find.text('Exams are close, any tips?'), findsOneWidget);

    await tester.tap(find.text('Exams are close, any tips?'));
    await tester.pumpAndSettle();
    expect(find.text('Short breaks help.'), findsOneWidget);
    expect(find.byKey(const ValueKey('counselor-label')), findsOneWidget);
  });

  testWidgets('new post: shows the alias and rules, then appears in the feed', (
    tester,
  ) async {
    final api = FakeCommunityApi();
    await pumpCommunity(tester, api);
    await tester.tap(find.byKey(const ValueKey('community-new')));
    await tester.pumpAndSettle();
    expect(find.textContaining('You post as Calm Owl 42'), findsOneWidget);
    expect(find.textContaining('Be kind.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('compose-text')),
      'Feeling better today',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('compose-submit')));
    await tester.pumpAndSettle();
    expect(api.created, ['Feeling better today']);
    expect(find.text('Feeling better today'), findsOneWidget); // back in feed
  });

  testWidgets('danger words: help message first, then "not published"', (
    tester,
  ) async {
    final api = FakeCommunityApi()..danger = true;
    await pumpCommunity(tester, api, at: '/community/new');
    await tester.enterText(
      find.byKey(const ValueKey('compose-text')),
      'made-up danger text',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('compose-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
    expect(find.text('Your post was not published.'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('help-close')));
    await tester.pumpAndSettle();
    expect(find.text('Your post was not published.'), findsOneWidget);
  });

  testWidgets('report: pick a reason, the post leaves the feed', (
    tester,
  ) async {
    final api = FakeCommunityApi();
    await pumpCommunity(tester, api);
    await tester.tap(find.text('Exams are close, any tips?'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('post-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing); // not my post
    await tester.tap(find.byKey(const ValueKey('menu-report')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('report-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('report-unkind')));
    await tester.pumpAndSettle();
    expect(api.reports, [('p1', ReportReason.unkind)]);
    expect(find.text('Exams are close, any tips?'), findsNothing);
  });

  testWidgets('my own post: Edit and Delete, no Report', (tester) async {
    final api = FakeCommunityApi();
    await pumpCommunity(tester, api, at: '/community/post/p2');
    await tester.tap(find.byKey(const ValueKey('post-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.byKey(const ValueKey('menu-report')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('menu-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();
    expect(api.posts.where((p) => p.id == 'p2'), isEmpty);
  });

  testWidgets('my posts shows each status', (tester) async {
    await pumpCommunity(tester, FakeCommunityApi(), at: '/community/mine');
    expect(find.text('Not published'), findsOneWidget);
    expect(find.text('Under review'), findsOneWidget);
  });

  testWidgets('support updates the count', (tester) async {
    final api = FakeCommunityApi();
    await pumpCommunity(tester, api);
    expect(find.text('Support · 1'), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('support-p1')));
    await tester.pumpAndSettle();
    expect(api.supports, [('p1', true)]);
    expect(find.text('Support · 2'), findsOneWidget);
  });
}

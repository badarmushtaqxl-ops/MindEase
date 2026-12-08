import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/auth/auth_service.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/links.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/features/admin/admin.dart';
import 'package:mindease/features/admin/data/admin_api.dart';
import 'package:mindease/features/admin/ui/dashboard_page.dart'
    show calmerPercent;

import 'support/fake_api_client.dart';

Finder key(String k) => find.byKey(ValueKey(k));

const _a = '/api/v1/admin';

/// A 1x1 PNG (made-up picture for the upload test).
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0, 0, 0, 13, 0x49, 0x48, 0x44, 0x52, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0,
  0x1F, 0x15, 0xC4, 0x89, 0, 0, 0, 13, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C,
  0x63, 0, 1, 0, 0, 5, 0, 1, 0x0D, 0x0A, 0x2D, 0xB4, 0, 0, 0, 0, 0x49, 0x45,
  0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Map<String, Object?> _counts() => {
  'students': 18,
  'counselors': 2,
  'counselors_verified': 1,
  'counselors_waiting': 1,
  'admins': 1,
  'suspended': 0,
  'open_reports': 2,
  'upcoming_appointments': 5,
  'content_active': 7,
};

Map<String, Object?> _overview({int minGroup = 5, int? activeToday = 12}) => {
  'students': 18,
  'students_new_week': 3,
  'students_new_prev_week': 1,
  'active_today': activeToday,
  'active_yesterday': 9,
  'checkins_week': 40,
  'checkins_prev_week': 44,
  'content_active': 7,
  'content_new_week': 0,
  'counselors_waiting': 1,
  'appointments_week': 4,
  'appointments_prev_week': 4,
  'min_group_size': minGroup,
};

List<Map<String, Object?>> _days(int n, {bool hideFirst = true}) {
  final today = DateTime(2026, 12, 7);
  return [
    for (var i = n - 1; i >= 0; i--)
      {
        'day': today
            .subtract(Duration(days: i))
            .toIso8601String()
            .substring(0, 10),
        'students': hideFirst && i == n - 1 ? null : 12,
      },
  ];
}

Map<String, Object?> _content(
  String id,
  String slug, {
  bool active = true,
  bool thumb = false,
  String type = 'exercise',
  String? url,
  Map<String, String> body = const {},
}) => {
  'id': id,
  'slug': slug,
  'type': type,
  'title': {'en': 'Title $slug', 'ur': 'عنوان'},
  'description': {'en': 'About $slug'},
  'body': body,
  'url': url,
  'app_route': null,
  'duration_minutes': 5,
  'tags': ['calm'],
  'target_levels': ['high'],
  'topics': <String>[],
  'is_active': active,
  'has_thumbnail': thumb,
};

Map<String, Object?> _account(
  String id,
  String name,
  String role, {
  String status = 'active',
  bool? verified,
}) => {
  'id': id,
  'full_name': name,
  'email': '$id@dev.mindease.edu',
  'role': role,
  'status': status,
  'created_at': '2026-12-01T10:00:00Z',
  'counselor_verified': verified,
};

Map<String, Object?> _report(String id, String kind, String status) => {
  'kind': kind,
  'id': id,
  'post_id': 'p1',
  'alias': 'CalmRiver42',
  'text': 'Made-up reported text $id',
  'status': status,
  'report_count': 2,
  'reasons': {'unkind': 1, 'spam': 1},
  'first_reported_at': '2026-12-06T08:00:00Z',
  'last_reported_at': '2026-12-06T09:00:00Z',
};

/// The whole admin API with made-up numbers (and the 7-day dashboard).
Map<String, Object?> adminRoutes({
  Map<String, Object?>? levels,
  Map<String, Object?>? overview,
}) => {
  'GET /api/v1/me': {'id': 'admin-1', 'role': 'admin'},
  'GET $_a/counts': _counts(),
  'GET $_a/overview': overview ?? _overview(),
  for (final d in const [7, 14, 30]) ...{
    'GET $_a/level-totals?days=$d':
        levels ??
        {'days': d, 'low': 6, 'moderate': 7, 'high': null, 'students': 13},
    'GET $_a/active-by-day?days=$d': _days(d),
  },
  'GET $_a/accounts?role=counselor&status=active': [
    _account('k2', 'Mr. Bilal Ahmed (dev)', 'counselor', verified: false),
  ],
  'GET $_a/content-stats': [
    {
      'content_id': 'c1',
      'slug': 'box-breathing',
      'views': 30,
      'favourites': 12,
      'ratings': 8,
      'avg_before': 4.0,
      'avg_after': 2.5,
      'avg_improvement': 1.5,
    },
    {
      'content_id': 'c2',
      'slug': 'sleep-story',
      'views': null,
      'favourites': null,
      'ratings': null,
      'avg_improvement': null,
    },
    {
      'content_id': 'c3',
      'slug': 'nature-sounds',
      'views': 9,
      'favourites': 0,
      'ratings': 2,
      'avg_before': null,
      'avg_after': null,
      'avg_improvement': null,
    },
  ],
  'GET $_a/content': [
    _content('c1', 'box-breathing', thumb: true, body: {'en': 'Step 1. In.'}),
    _content('c2', 'sleep-story', active: false),
    _content(
      'c3',
      'nature-sounds',
      type: 'video',
      url: 'https://www.youtube.com/watch?v=dEmVeTsQEqQ',
    ),
  ],
  'GET $_a/content/c1/thumbnail': _png.toList(),
  'GET $_a/accounts': [
    _account('s1', 'Demo Student 01', 'student'),
    _account('k1', 'Dr. Sana Malik (dev)', 'counselor', verified: true),
    _account('k2', 'Mr. Bilal Ahmed (dev)', 'counselor', verified: false),
    _account('s2', 'Demo Student 02', 'student', status: 'suspended'),
    _account('admin-1', 'Dev Admin', 'admin'),
  ],
  'POST $_a/accounts/k2/approve': _account(
    'k2',
    'Mr. Bilal Ahmed (dev)',
    'counselor',
    verified: true,
  ),
  'POST $_a/accounts/s1/deactivate': _account(
    's1',
    'Demo Student 01',
    'student',
    status: 'suspended',
  ),
  'POST $_a/accounts/s2/reactivate': _account(
    's2',
    'Demo Student 02',
    'student',
  ),
  'POST $_a/accounts/admin-1/deactivate': const ApiException(
    code: 'own_account',
    message: 'You cannot change your own account.',
    statusCode: 409,
  ),
  'POST $_a/content': (Object? body) =>
      _content('c9', '${(body as Map)['slug']}'),
  'PUT $_a/content/c1': (Object? body) => _content('c1', 'box-breathing'),
  'PUT $_a/content/c2': (Object? body) => _content('c2', 'sleep-story'),
  'DELETE $_a/content/c1': null,
  'PUT $_a/content/c1/thumbnail': {
    'content_id': 'c1',
    'mime': 'image/png',
    'size': 70,
  },
  'DELETE $_a/content/c1/thumbnail': null,
  'GET $_a/appointment-counts': {
    'pending': 3,
    'confirmed': 2,
    'completed': 3,
    'rejected': 1,
    'cancelled': 1,
    'upcoming': 5,
    'unpaid': 0,
  },
  'GET $_a/appointments': [
    {
      'id': 'a1',
      'starts_at': '2026-12-09T10:00:00Z',
      'counselor_name': 'Dr. Sana Malik (dev)',
      'session_type': 'video',
      'status': 'pending',
    },
    {
      'id': 'a2',
      'starts_at': '2026-12-02T10:00:00Z',
      'counselor_name': 'Dr. Sana Malik (dev)',
      'session_type': 'chat',
      'status': 'completed',
    },
  ],
  'GET $_a/reports?status=open': [
    _report('r1', 'post', 'under_review'),
    _report('r2', 'reply', 'under_review'),
  ],
  'GET $_a/reports?status=closed': <Object?>[],
  'POST $_a/reports/post/r1/hide': {
    'kind': 'post',
    'id': 'r1',
    'status': 'removed',
  },
  'GET $_a/activity-log?limit=5': _activity(2),
  'GET $_a/activity-log?limit=10': _activity(2),
};

/// [n] made-up log lines, newest first: an admin approving a counsellor,
/// a student's check-in, then content edits.
List<Map<String, Object?>> _activity(int n) => [
  for (var i = 0; i < n; i++)
    switch (i) {
      0 => {
        'id': 'l1',
        'actor_role': 'admin',
        'actor_name': 'Dev Admin',
        'action': 'counselor_approved',
        'category': 'accounts',
        'target_kind': 'user',
        'target_id': 'k1',
        'target_name': 'Dr. Sana Malik (dev)',
        'created_at': '2026-12-07T09:00:00Z',
      },
      1 => {
        'id': 'l2',
        'actor_role': 'student',
        'actor_name': null,
        'action': 'checkin_submitted',
        'category': 'checkin',
        'target_kind': null,
        'target_id': null,
        'created_at': '2026-12-07T08:00:00Z',
      },
      _ => {
        'id': 'l${i + 1}',
        'actor_role': 'admin',
        'actor_name': 'Dev Admin',
        'action': 'content_updated',
        'category': 'content',
        'target_kind': 'content',
        'target_id': 'c1',
        'target_name': 'Item number ${i + 1}',
        'created_at': '2026-12-06T08:00:00Z',
      },
    },
];

class Portal {
  Portal(this.api, this.auth, this.picked, this.opened);

  final RoutedApiClient api;
  final FakeAuthService auth;
  final List<PickedImage?> picked;
  final List<String> opened;
}

/// The admin web app on a laptop-sized window (or [size]).
Future<Portal> openPortal(
  WidgetTester tester, {
  Map<String, Object?>? routes,
  bool loggedIn = true,
  bool recovery = false,
  AuthLinkProblem? linkProblem,
  bool openedByEmailLink = false,
  Size size = const Size(1366, 900),
  PickedImage? pick,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = RoutedApiClient(routes ?? adminRoutes());
  final auth = FakeAuthService(loggedIn: loggedIn, recovery: recovery)
    ..problem = linkProblem;
  final picked = <PickedImage?>[];
  final opened = <String>[];
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        authServiceProvider.overrideWithValue(auth),
        openedByEmailLinkProvider.overrideWithValue(openedByEmailLink),
        linkOpenerProvider.overrideWithValue((url) async {
          opened.add(url);
          return true;
        }),
        imagePickerProvider.overrideWithValue(() async {
          picked.add(pick);
          return pick;
        }),
      ],
      child: const AdminPortalApp(useGoogleFonts: false),
    ),
  );
  await tester.pumpAndSettle();
  return Portal(api, auth, picked, opened);
}

Future<void> tap(WidgetTester tester, String k) async {
  await tester.ensureVisible(key(k));
  await tester.pumpAndSettle();
  await tester.tap(key(k));
  await tester.pumpAndSettle();
}

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(key('admin-email'), 'admin@dev.mindease.edu');
  await tester.enterText(key('admin-password'), 'admin-dev-1');
  await tap(tester, 'admin-sign-in');
}

void main() {
  group('login', () {
    testWidgets('an admin signs in and sees the dashboard', (tester) async {
      final p = await openPortal(tester, loggedIn: false);
      expect(key('admin-sign-in'), findsOneWidget);
      await signIn(tester);
      expect(p.auth.actions, contains('signIn admin@dev.mindease.edu'));
      expect(find.text('Dashboard'), findsWidgets);
      expect(key('chart-levels'), findsOneWidget);
    });

    testWidgets('forgot password sends the link to the typed email', (
      tester,
    ) async {
      final p = await openPortal(tester, loggedIn: false);
      await tap(tester, 'admin-forgot');
      await tester.enterText(key('admin-reset-email'), ' Admin@Example.com ');
      await tap(tester, 'admin-reset-send');
      expect(p.auth.actions, ['reset admin@example.com']);
      expect(find.textContaining('reset link is on its way'), findsOneWidget);
    });

    testWidgets('the reset link opens "Set a new password", then sign in '
        'again', (tester) async {
      final p = await openPortal(tester, recovery: true);
      expect(key('admin-new-password'), findsOneWidget);
      expect(key('chart-levels'), findsNothing);
      bool saveOn() =>
          tester
              .widget<FilledButton>(
                find.descendant(
                  of: key('admin-new-password-save'),
                  matching: find.byType(FilledButton),
                ),
              )
              .onPressed !=
          null;
      await tester.enterText(key('admin-new-password'), 'weak');
      await tester.enterText(key('admin-new-password-repeat'), 'weak');
      await tester.pump();
      expect(saveOn(), isFalse);
      await tester.enterText(key('admin-new-password'), 'New-pass-1');
      await tester.enterText(key('admin-new-password-repeat'), 'New-pass-2');
      await tester.pump();
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(saveOn(), isFalse);
      // Each field has its own eye.
      expect(key('admin-new-password-eye'), findsOneWidget);
      expect(key('admin-new-password-repeat-eye'), findsOneWidget);
      await tester.enterText(key('admin-new-password-repeat'), 'New-pass-1');
      await tap(tester, 'admin-new-password-save');
      expect(p.auth.actions, ['setNewPassword', 'signOut']);
      expect(key('admin-sign-in'), findsOneWidget);
      expect(key('admin-password-saved'), findsOneWidget);
    });

    testWidgets('an expired link: clear page, a new link, back to sign in', (
      tester,
    ) async {
      final p = await openPortal(
        tester,
        loggedIn: false,
        linkProblem: AuthLinkProblem.expired,
      );
      expect(find.text('This link no longer works'), findsOneWidget);
      await tester.enterText(key('admin-link-email'), 'Admin@Example.com');
      await tester.pump();
      await tap(tester, 'resend-email');
      expect(p.auth.actions, ['reset admin@example.com']);
      expect(key('admin-link-message'), findsOneWidget);
      await tap(tester, 'admin-link-to-login');
      expect(key('admin-sign-in'), findsOneWidget);
    });

    testWidgets('a student confirming the email here: "Email confirmed", '
        'not let in', (tester) async {
      final p = await openPortal(
        tester,
        openedByEmailLink: true,
        routes: {
          ...adminRoutes(),
          'GET /api/v1/me': {'id': 'x', 'role': 'student'},
        },
      );
      expect(find.text('Email confirmed'), findsOneWidget);
      expect(p.auth.actions, ['signOut']);
      expect(key('chart-levels'), findsNothing);
      await tap(tester, 'admin-confirmed-to-login');
      expect(key('admin-sign-in'), findsOneWidget);
    });

    for (final role in ['student', 'counselor']) {
      testWidgets('a $role is refused and signed out again', (tester) async {
        final p = await openPortal(
          tester,
          loggedIn: false,
          routes: {
            ...adminRoutes(),
            'GET /api/v1/me': {'id': 'x', 'role': role},
          },
        );
        await signIn(tester);
        expect(key('admin-login-error'), findsOneWidget);
        expect(find.textContaining('for admins only'), findsOneWidget);
        expect(p.auth.actions.last, 'signOut');
        expect(p.auth.loggedIn, isFalse);
        expect(key('chart-levels'), findsNothing);
        expect(p.api.calls.where((c) => c.contains('/admin/')), isEmpty);
      });
    }

    testWidgets('a bad email is refused; a good one is sent in lower case', (
      tester,
    ) async {
      final p = await openPortal(tester, loggedIn: false);
      await tester.enterText(key('admin-email'), 'admin@dev');
      await tester.enterText(key('admin-password'), 'x');
      await tap(tester, 'admin-sign-in');
      expect(
        find.text('Please enter a valid email, like name@example.com.'),
        findsOneWidget,
      );
      expect(p.auth.actions, isEmpty);
      await tester.enterText(key('admin-email'), ' Admin@Dev.MindEase.edu ');
      await tap(tester, 'admin-sign-in');
      expect(p.auth.actions, ['signIn admin@dev.mindease.edu']);
    });

    testWidgets('a saved non-admin session goes back to the login', (
      tester,
    ) async {
      final p = await openPortal(
        tester,
        routes: {
          ...adminRoutes(),
          'GET /api/v1/me': {'id': 'x', 'role': 'student'},
        },
      );
      expect(key('admin-sign-in'), findsOneWidget);
      expect(find.textContaining('for admins only'), findsOneWidget);
      expect(p.auth.loggedIn, isFalse);
    });

    testWidgets('a suspended account gets a clear message', (tester) async {
      await openPortal(
        tester,
        loggedIn: false,
        routes: {
          ...adminRoutes(),
          'GET /api/v1/me': const ApiException(
            code: 'account_suspended',
            message: 'This account is suspended.',
            statusCode: 403,
          ),
        },
      );
      await signIn(tester);
      expect(find.text('This account is suspended.'), findsOneWidget);
    });

    testWidgets('log out asks first, then shows the login', (tester) async {
      final p = await openPortal(tester);
      await tap(tester, 'admin-profile');
      expect(find.text('Signed in as admin'), findsOneWidget);
      await tap(tester, 'admin-logout');
      await tap(tester, 'confirm-ok');
      expect(p.auth.actions, contains('signOut'));
      expect(key('admin-sign-in'), findsOneWidget);
    });
  });

  group('dashboard', () {
    testWidgets('KPI cards: icon, number, label; groups under 5 hidden', (
      tester,
    ) async {
      await openPortal(tester);
      expect(key('page-title'), findsOneWidget);
      Finder inCard(String card, Finder f) =>
          find.descendant(of: key(card), matching: f);
      expect(inCard('kpi-students', find.text('18')), findsOneWidget);
      expect(inCard('kpi-students', find.text('Total students')), findsOne);
      // No trend lines under the numbers any more.
      expect(find.textContaining('new this week'), findsNothing);
      expect(find.textContaining('vs yesterday'), findsNothing);
      expect(find.textContaining('vs last week'), findsNothing);
      expect(find.text('Waiting for your review'), findsNothing);
      expect(inCard('kpi-pending', find.text('1')), findsOneWidget);
      expect(inCard('legend-high', find.text('Hidden (<5)')), findsOneWidget);
      expect(inCard('legend-low', find.textContaining('6  ·  46%')), findsOne);
      expect(find.textContaining('1 day(s) hidden'), findsOneWidget);
      // Most helpful content: opened / favourites, ONE plain "calmer" badge.
      expect(find.text('Most helpful content'), findsOneWidget);
      expect(
        inCard(
          'helpful-box-breathing',
          find.text('Opened 30 times · 12 favourites'),
        ),
        findsOneWidget,
      );
      // (4.0 − 2.5) ÷ 4.0 = 37.5 % → 38 %
      expect(
        inCard('calmer-box-breathing', find.text('38% calmer after use')),
        findsOneWidget,
      );
      expect(
        inCard('calmer-nature-sounds', find.text('Not enough ratings yet')),
        findsOneWidget,
      );
      expect(key('opened-bar-box-breathing'), findsOneWidget);
      expect(key('helpful-sleep-story'), findsNothing);
      expect(find.textContaining('→'), findsNothing); // no before → after
      expect(find.textContaining('points'), findsNothing);
      expect(
        find.text(
          "Calmer = how much students' own stress rating (1–10) dropped "
          'after using it.',
        ),
        findsOneWidget,
      );
      expect(find.text('Counselor approved'), findsWidgets); // recent activity
      expect(key('demo-mode'), findsNothing); // real rule: 5
      expect(key('badge-reports'), findsOneWidget);
      expect(key('badge-accounts'), findsOneWidget);
    });

    testWidgets('a hidden number shows "Hidden"', (tester) async {
      await openPortal(
        tester,
        routes: adminRoutes(overview: _overview(activeToday: null)),
      );
      final card = key('kpi-active-today');
      expect(
        find.descendant(of: card, matching: find.text('Hidden (<5)')),
        findsOneWidget,
      );
    });

    test('calmer percent: (before − after) ÷ before, rounded', () {
      expect(calmerPercent(7.6, 5.0), 34);
      expect(calmerPercent(4.0, 2.5), 38);
      expect(calmerPercent(5.0, 5.0), 0);
      expect(calmerPercent(null, 3.0), isNull);
    });

    testWidgets('recent activity: latest 5 only, "View all" opens the log', (
      tester,
    ) async {
      final p = await openPortal(
        tester,
        routes: {
          ...adminRoutes(),
          'GET $_a/activity-log?limit=5': _activity(7),
        },
      );
      final feed = key('recent-activity');
      expect(
        find.descendant(of: feed, matching: find.text('Content updated')),
        findsNWidgets(3), // lines 3–5 of 7
      );
      await tap(tester, 'activity-view-all');
      expect(p.api.calls, contains('GET $_a/activity-log?limit=10'));
      expect(key('page-title'), findsOneWidget);
      expect(find.text('Activity log'), findsWidgets);
    });

    testWidgets('gold highlights: active menu marker and demo chip', (
      tester,
    ) async {
      await openPortal(
        tester,
        routes: adminRoutes(overview: _overview(minGroup: 1)),
      );
      expect(key('nav-active-dashboard'), findsOneWidget);
      expect(key('nav-active-accounts'), findsNothing);
      expect(key('demo-mode'), findsOneWidget);
      expect(key('page-header'), findsOneWidget);
    });

    testWidgets('most helpful content shows the top 5 items only', (
      tester,
    ) async {
      final routes = adminRoutes();
      routes['GET $_a/content-stats'] = [
        for (var i = 1; i <= 7; i++)
          {
            'content_id': 'x$i',
            'slug': 'item-$i',
            'views': 10 * i,
            'favourites': i,
            'ratings': null,
            'avg_before': null,
            'avg_after': null,
            'avg_improvement': null,
          },
      ];
      await openPortal(tester, routes: routes);
      for (var i = 3; i <= 7; i++) {
        expect(key('helpful-item-$i'), findsOneWidget);
      }
      expect(key('helpful-item-1'), findsNothing);
      expect(key('helpful-item-2'), findsNothing);
    });

    testWidgets('demo setting below 5 shows the demo label', (tester) async {
      await openPortal(
        tester,
        routes: adminRoutes(overview: _overview(minGroup: 1)),
      );
      expect(key('demo-mode'), findsOneWidget);
      expect(find.text('Demo mode — small groups shown'), findsOneWidget);
    });

    testWidgets('all level groups hidden → no donut, a clear note', (
      tester,
    ) async {
      await openPortal(
        tester,
        routes: adminRoutes(
          levels: {
            'days': 7,
            'low': null,
            'moderate': null,
            'high': null,
            'students': null,
          },
        ),
      );
      expect(find.textContaining('No level to show'), findsOneWidget);
    });

    for (final d in const [14, 30]) {
      testWidgets('period $d asks for $d days', (tester) async {
        final p = await openPortal(tester);
        await tap(tester, 'period-$d');
        expect(p.api.calls, contains('GET $_a/level-totals?days=$d'));
        expect(p.api.calls, contains('GET $_a/active-by-day?days=$d'));
        expect(find.textContaining('last $d days'), findsWidgets);
      });
    }

    testWidgets('quick action: approve a waiting counsellor', (tester) async {
      final p = await openPortal(tester);
      expect(find.text('Mr. Bilal Ahmed (dev)'), findsOneWidget);
      await tap(tester, 'quick-approve-k2');
      await tap(tester, 'confirm-ok');
      expect(p.api.calls, contains('POST $_a/accounts/k2/approve'));
      expect(find.text('Counsellor approved.'), findsOneWidget);
    });

    testWidgets('quick action: add content opens the form', (tester) async {
      await openPortal(tester);
      await tap(tester, 'quick-add-content');
      expect(key('content-slug'), findsOneWidget);
    });

    testWidgets('search from the dashboard opens accounts', (tester) async {
      final p = await openPortal(
        tester,
        routes: {...adminRoutes(), 'GET $_a/accounts?q=sana': <Object?>[]},
      );
      await tester.enterText(key('admin-search'), 'sana');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Accounts'), findsWidgets);
      expect(p.api.calls, contains('GET $_a/accounts?q=sana'));
    });
  });

  group('accounts', () {
    testWidgets('approve a waiting counsellor', (tester) async {
      final p = await openPortal(tester);
      await tap(tester, 'nav-accounts');
      expect(find.text('Mr. Bilal Ahmed (dev)'), findsOneWidget);
      expect(key('unapprove-k1'), findsOneWidget);
      expect(key('approve-k1'), findsNothing);
      await tap(tester, 'approve-k2');
      await tap(tester, 'confirm-ok');
      expect(p.api.calls, contains('POST $_a/accounts/k2/approve'));
      expect(find.text('Counsellor approved.'), findsOneWidget);
    });

    testWidgets('waiting filter shows only unverified counsellors', (
      tester,
    ) async {
      await openPortal(tester);
      await tap(tester, 'nav-accounts');
      await tap(tester, 'filter-waiting');
      expect(find.text('Mr. Bilal Ahmed (dev)'), findsOneWidget);
      expect(find.text('Demo Student 01'), findsNothing);
    });

    testWidgets('deactivate asks first; cancel does nothing', (tester) async {
      final p = await openPortal(tester);
      await tap(tester, 'nav-accounts');
      await tap(tester, 'deactivate-s1');
      await tap(tester, 'confirm-cancel');
      expect(p.api.calls, isNot(contains('POST $_a/accounts/s1/deactivate')));
      await tap(tester, 'deactivate-s1');
      await tap(tester, 'confirm-ok');
      expect(p.api.calls, contains('POST $_a/accounts/s1/deactivate'));
      await tap(tester, 'reactivate-s2');
      await tap(tester, 'confirm-ok');
      expect(p.api.calls, contains('POST $_a/accounts/s2/reactivate'));
    });

    testWidgets('own account: the backend message is shown', (tester) async {
      await openPortal(tester);
      await tap(tester, 'nav-accounts');
      await tap(tester, 'deactivate-admin-1');
      await tap(tester, 'confirm-ok');
      expect(find.text('You cannot change your own account.'), findsOneWidget);
    });

    testWidgets('role filter and search go to the backend', (tester) async {
      final p = await openPortal(
        tester,
        routes: {
          ...adminRoutes(),
          'GET $_a/accounts?role=counselor': <Object?>[],
          'GET $_a/accounts?role=counselor&q=sana': <Object?>[],
        },
      );
      await tap(tester, 'nav-accounts');
      await tap(tester, 'filter-role');
      await tester.tap(find.text('Counsellors').last);
      await tester.pumpAndSettle();
      await tester.enterText(key('admin-search'), 'sana');
      await tester.pumpAndSettle();
      expect(p.api.calls, contains('GET $_a/accounts?role=counselor&q=sana'));
      expect(find.text('No accounts match "sana".'), findsOneWidget);
    });
  });

  group('content', () {
    testWidgets('add an item: English title needed, then saved', (
      tester,
    ) async {
      final p = await openPortal(tester);
      await tap(tester, 'nav-content');
      await tap(tester, 'content-add');
      await tester.enterText(key('content-slug'), 'evening-walk');
      await tap(tester, 'content-save');
      expect(find.text('An English title is needed.'), findsOneWidget);
      expect(p.api.calls, isNot(contains('POST $_a/content')));

      await tester.enterText(key('content-title-en'), 'Evening walk');
      await tester.enterText(key('content-title-ur_latn'), 'Shaam ki sair');
      await tester.enterText(key('content-tags'), 'walk, calm ,');
      await tap(tester, 'content-level-moderate');
      await tap(tester, 'content-save');
      final body = p.api.bodies['POST $_a/content']! as Map;
      expect(body['slug'], 'evening-walk');
      expect(body['title'], {'en': 'Evening walk', 'ur_latn': 'Shaam ki sair'});
      expect(body['tags'], ['walk', 'calm']);
      expect(body['target_levels'], ['moderate']);
      expect(body['is_active'], true);
      expect(find.text('Content added.'), findsOneWidget);
    });

    testWidgets('a bad link is refused before sending', (tester) async {
      final p = await openPortal(tester);
      await tap(tester, 'nav-content');
      await tap(tester, 'edit-box-breathing');
      expect(find.text('Title box-breathing'), findsWidgets);
      await tester.enterText(key('content-url'), 'http://example.com');
      await tap(tester, 'content-save');
      expect(find.text('The link must start with https://'), findsOneWidget);
      expect(p.api.calls, isNot(contains('PUT $_a/content/c1')));
    });

    testWidgets('hide (soft delete) and publish again', (tester) async {
      final p = await openPortal(tester);
      await tap(tester, 'nav-content');
      expect(find.text('Hidden'), findsOneWidget); // sleep-story
      await tap(tester, 'hide-box-breathing');
      await tap(tester, 'confirm-ok');
      expect(p.api.calls, contains('DELETE $_a/content/c1'));
      await tap(tester, 'show-sleep-story');
      final body = p.api.bodies['PUT $_a/content/c2']! as Map;
      expect(body['is_active'], true);
    });

    testWidgets('thumbnail: shown, uploaded, removed', (tester) async {
      final p = await openPortal(tester, pick: PickedImage('calm.png', _png));
      await tap(tester, 'nav-content');
      expect(key('thumb-image-box-breathing'), findsOneWidget);
      await tap(tester, 'thumb-box-breathing');
      expect(p.picked, hasLength(1));
      expect(p.api.calls, contains('PUT $_a/content/c1/thumbnail'));
      expect(find.text('Thumbnail saved.'), findsOneWidget);
      await tap(tester, 'thumb-remove-box-breathing');
      expect(p.api.calls, contains('DELETE $_a/content/c1/thumbnail'));
    });

    testWidgets('a refused picture shows the backend message', (tester) async {
      await openPortal(
        tester,
        pick: PickedImage('big.png', _png),
        routes: {
          ...adminRoutes(),
          'PUT $_a/content/c1/thumbnail': const ApiException(
            code: 'thumbnail_too_big',
            message: 'The picture is too big (at most 1 MB).',
            statusCode: 413,
          ),
        },
      );
      await tap(tester, 'nav-content');
      await tap(tester, 'thumb-box-breathing');
      expect(
        find.text('The picture is too big (at most 1 MB).'),
        findsOneWidget,
      );
    });

    testWidgets('the top bar search filters the list', (tester) async {
      await openPortal(tester);
      await tap(tester, 'nav-content');
      expect(find.text('Title sleep-story'), findsOneWidget); // hidden shown
      await tester.enterText(key('admin-search'), 'box');
      await tester.pumpAndSettle();
      expect(find.text('Title box-breathing'), findsOneWidget);
      expect(find.text('Title sleep-story'), findsNothing);
    });

    testWidgets('preview: a video plays inside the portal, Open link works', (
      tester,
    ) async {
      final p = await openPortal(tester);
      await tap(tester, 'nav-content');
      await tap(tester, 'preview-nature-sounds');
      expect(key('content-preview'), findsOneWidget);
      expect(key('embed-dEmVeTsQEqQ'), findsOneWidget);
      await tap(tester, 'preview-open-link');
      expect(p.opened, ['https://www.youtube.com/watch?v=dEmVeTsQEqQ']);
      await tap(tester, 'preview-close');
      expect(key('content-preview'), findsNothing);
    });

    testWidgets('preview: an exercise shows its text and picture', (
      tester,
    ) async {
      await openPortal(tester);
      await tap(tester, 'nav-content');
      await tap(tester, 'preview-box-breathing');
      expect(
        find.descendant(
          of: key('preview-body-en'),
          matching: find.text('Step 1. In.'),
        ),
        findsOneWidget,
      );
      expect(key('thumb-image-box-breathing-big'), findsOneWidget);
      expect(key('preview-open-link'), findsNothing);
      expect(
        find.text('No outside link: this item is our own text.'),
        findsOne,
      );
    });

    testWidgets('cancelled picker sends nothing', (tester) async {
      final p = await openPortal(tester);
      await tap(tester, 'nav-content');
      await tap(tester, 'thumb-box-breathing');
      expect(p.api.calls.where((c) => c.startsWith('PUT')), isEmpty);
    });
  });

  testWidgets('appointments: counts and list, no student names', (
    tester,
  ) async {
    await openPortal(tester);
    await tap(tester, 'nav-appointments');
    expect(
      find.descendant(of: key('appt-upcoming'), matching: find.text('5')),
      findsOneWidget,
    );
    // a1 = video (pending), a2 = chat (completed); DataRow keys are not widgets.
    expect(find.text('Video'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.textContaining('Demo Student'), findsNothing);
    await tap(tester, 'appt-filter-completed');
    expect(find.text('Video'), findsNothing);
    expect(find.text('Chat'), findsOneWidget);
  });

  testWidgets('reported posts: hide one, closed tab is empty', (tester) async {
    final p = await openPortal(tester);
    await tap(tester, 'nav-reports');
    expect(find.text('Made-up reported text r1'), findsOneWidget);
    expect(find.text('Unkind × 1'), findsWidgets);
    await tap(tester, 'report-hide-r1');
    await tap(tester, 'confirm-ok');
    expect(p.api.calls, contains('POST $_a/reports/post/r1/hide'));
    await tap(tester, 'reports-closed');
    expect(find.text('No closed reports yet.'), findsOneWidget);
  });

  testWidgets('activity log: students stay unnamed; "On" names the item', (
    tester,
  ) async {
    await openPortal(tester);
    await tap(tester, 'nav-activity');
    expect(find.text('Dev Admin (admin)'), findsOneWidget);
    expect(find.text('Counselor approved'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(
      find.text('Dr. Sana Malik (dev)'),
      findsOneWidget,
    ); // the "On" column
    expect(key('activity-more'), findsNothing); // fewer than 10
  });

  testWidgets('activity log: latest 10, then "Show more"', (tester) async {
    final p = await openPortal(
      tester,
      routes: {
        ...adminRoutes(),
        'GET $_a/activity-log?limit=10': _activity(10),
        'GET $_a/activity-log?limit=20': _activity(13),
      },
    );
    await tap(tester, 'nav-activity');
    expect(find.text('Showing the latest 10'), findsOneWidget);
    expect(find.text('Item number 10'), findsOneWidget);
    expect(find.text('Item number 11'), findsNothing);
    await tap(tester, 'activity-more');
    expect(p.api.calls, contains('GET $_a/activity-log?limit=20'));
    expect(find.text('Showing the latest 13'), findsOneWidget);
    expect(find.text('Item number 13'), findsOneWidget);
    expect(key('activity-more'), findsNothing); // nothing older
  });

  testWidgets('only /api/v1/admin/* routes (and /me) are used', (tester) async {
    final p = await openPortal(tester);
    for (final page in [
      'accounts',
      'content',
      'appointments',
      'reports',
      'activity',
      'dashboard',
    ]) {
      await tap(tester, 'nav-$page');
    }
    final other = p.api.calls.where(
      (c) => !c.contains(' $_a/') && c != 'GET /api/v1/me',
    );
    expect(other, isEmpty);
  });

  group('layout', () {
    const sizes = {
      'laptop 1280x720': Size(1280, 720),
      'small laptop 1024x640': Size(1024, 640),
      'narrow window 760x900': Size(760, 900),
      'wide screen 1600x900': Size(1600, 900),
    };
    for (final s in sizes.entries) {
      testWidgets('every page fits on ${s.key}', (tester) async {
        await openPortal(tester, size: s.value);
        final narrow = s.value.width < 900;
        for (final page in [
          'dashboard',
          'accounts',
          'content',
          'appointments',
          'reports',
          'activity',
        ]) {
          if (narrow) {
            await tester.tap(key('admin-menu'));
            await tester.pumpAndSettle();
          }
          await tap(tester, 'nav-$page');
          expect(tester.takeException(), isNull, reason: '$page on ${s.key}');
        }
      });
    }
  });
}

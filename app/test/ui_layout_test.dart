// Every main screen on a small, a normal and a large phone, in English, Urdu
// (right-to-left) and Roman Urdu, with large text too. The test fails on:
//   - any overflow ("RenderFlex overflowed" = cut-off content)
//   - two tappable things on top of each other (overlap)
//   - a tappable thing or a text field partly off the screen
//   - the text box hidden behind the keyboard (diary, chat)
//
// Screenshots (docs/screenshots/*.png) are written only when asked:
//   flutter test test/ui_layout_test.dart --update-goldens --dart-define=SCREENSHOTS=true
// They are pictures for the report, not a pass/fail check (fonts differ per machine).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/core/routing/app_paths.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/core/voice/speaker.dart';
import 'package:mindease/core/voice/voice_recorder.dart';
import 'package:mindease/features/chat/chat_routes.dart';
import 'package:mindease/features/chat/data/chat_api.dart';
import 'package:mindease/features/chat/data/chat_models.dart';
import 'package:mindease/features/checkin/checkin_routes.dart';
import 'package:mindease/features/checkin/data/checkin_api.dart';
import 'package:mindease/features/checkin/data/checkin_models.dart';
import 'package:mindease/features/diary/data/diary_api.dart';
import 'package:mindease/features/result_explain/data/explanation_api.dart';
import 'package:mindease/host/host_router.dart';

import 'chat_screen_test.dart' show FakeChatApi, FakeRecorder, FakeSpeaker;
import 'checkin_screens_test.dart' show FakeCheckinApi, prefsWith;
import 'diary_screen_test.dart' show FakeDiaryApi;
import 'support/demo_backend.dart';
import 'support/fake_api_client.dart';
import 'support/test_app.dart' show scrollToKey;
import 'why_this_result_test.dart' show FakeExplanationApi;

const screenshots = bool.fromEnvironment('SCREENSHOTS');

/// Phones (logical size). 320 wide is the smallest Android phone in use.
const phones = {
  'small': Size(320, 568),
  'normal': Size(360, 740),
  'large': Size(430, 932),
};

const locales = {
  'en': Locale('en'),
  'ur': Locale('ur'),
  'ur_latn': Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn'),
};

ChatMessage _msg(String id, String role, String text) => ChatMessage(
  id: id,
  role: role,
  content: text,
  safetyFlag: false,
  aiGenerated: role == 'assistant',
);

FakeChatApi chatWithHistory() => FakeChatApi(
  history: [
    _msg('1', 'user', 'kal mera exam hai aur bohot tension hai'),
    _msg(
      '2',
      'assistant',
      'Exam se pehle tension hona normal hai. Aaj raat 3 cheezein karein:\n'
          '1. 25 minute parhai, 5 minute break.\n'
          '2. Sab se mushkil topic pehle.\n'
          '3. Waqt par so jayein.',
    ),
  ],
  chats: [
    ChatSession(
      id: 's1',
      title: 'kal mera exam hai aur bohot tension hai',
      useResult: false,
      updatedAt: DateTime(2026, 12, 6, 21, 15),
    ),
    ChatSession(
      id: 's0',
      title: 'How do I prepare a CV for an internship?',
      useResult: true,
      updatedAt: DateTime(2026, 12, 4, 10, 2),
    ),
  ],
);

FakeCheckinApi checkinApi() =>
    FakeCheckinApi(
        answers: {for (var i = 1; i <= 10; i++) 'Q$i': 3},
        diary: const TodayDiaryPreview(
          text: 'Made-up diary: kal exam hai aur neend nahi aayi',
          topics: ['studies', 'sleep'],
        ),
      )
      ..historyItems = [
        HistoryItem(
          assessmentId: 'a-2',
          submittedAt: DateTime(2026, 12, 6, 15, 30),
          attempt: 2,
          qScore: 72.5,
          level: StressLevel.high,
          countsForDay: true,
        ),
        HistoryItem(
          assessmentId: 'a-1',
          submittedAt: DateTime(2026, 12, 6, 9, 5),
          attempt: 1,
          qScore: 40,
          level: StressLevel.moderate,
          countsForDay: false,
        ),
      ];

/// A main screen: its path, and what to do after it opened (e.g. save the diary).
class ScreenCase {
  const ScreenCase(
    this.name,
    this.path, {
    this.after,
    this.textField,
    this.routes,
  });

  final String name;
  final String path;
  final Future<void> Function(WidgetTester)? after;

  /// The text box that must stay visible above the keyboard.
  final String? textField;

  /// Backend answers that differ from the demo backend.
  final Map<String, Object?>? routes;
}

final screens = [
  const ScreenCase('intro', AppPaths.intro),
  ScreenCase(
    'intro_last',
    AppPaths.intro,
    after: (tester) async {
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(const ValueKey('intro-next')));
        await tester.pumpAndSettle();
      }
    },
  ),
  const ScreenCase('login', AppPaths.login),
  ScreenCase(
    'login_form',
    AppPaths.login,
    after: (tester) async {
      await tester.tap(find.byKey(const ValueKey('auth-sign-in')));
      await tester.pumpAndSettle();
    },
    textField: 'login-password',
  ),
  const ScreenCase('sign_up', AppPaths.signUp, textField: 'sign-up-department'),
  const ScreenCase('reset_password', AppPaths.resetPassword),
  const ScreenCase('home', AppPaths.home),
  const ScreenCase('habits_tab', AppPaths.habits),
  const ScreenCase('habit_log', AppPaths.habitsLog, textField: 'habit-steps'),
  ScreenCase('habit_log_flow', AppPaths.habitsLogThen('/result/a-1')),
  const ScreenCase('checkin_start', CheckinRoutes.start),
  const ScreenCase('question', CheckinRoutes.questions),
  const ScreenCase('review', CheckinRoutes.review),
  const ScreenCase('history', CheckinRoutes.history),
  const ScreenCase('attempt_result', '/checkin/result/a-1'),
  const ScreenCase('result', '/result/a-1'),
  const ScreenCase('library_tab', AppPaths.library),
  const ScreenCase('content_detail', '/content/c2'),
  const ScreenCase('content_breathing_item', '/content/c1'),
  const ScreenCase('breathing', AppPaths.breathing),
  const ScreenCase('care_tab', AppPaths.care),
  ScreenCase(
    'book',
    '/book?counselor=k1',
    textField: 'book-note',
    after: (tester) async {
      await scrollToKey(tester, 'book-note');
    },
  ),
  const ScreenCase('book_choose', '/book'),
  const ScreenCase('profile_tab', AppPaths.profile),
  const ScreenCase(
    'counselor_sign_up',
    AppPaths.counselorSignUp,
    textField: 'c-sign-up-password',
  ),
  const ScreenCase('counselor_home', AppPaths.counselorHome),
  const ScreenCase('counselor_sessions', '/counselor/sessions'),
  const ScreenCase('counselor_students', '/counselor/students'),
  const ScreenCase('counselor_student_levels', '/counselor/student/u-1'),
  const ScreenCase(
    'counselor_notes',
    '/counselor/notes',
    textField: 'note-text',
  ),
  const ScreenCase('counselor_profile', '/counselor/profile'),
  const ScreenCase(
    'counselor_waiting',
    AppPaths.counselorHome,
    routes: {
      'GET /api/v1/counselor/profile': {
        'user_id': 'c2',
        'title': 'Student Counselor, MPhil Psychology',
        'specialization': '',
        'bio': '',
        'fee_pkr': 1500,
        'session_types': ['video'],
        'languages': ['en'],
        'verified': false,
      },
    },
  ),
  const ScreenCase('result_saved', '/results/r-0'),
  const ScreenCase('diary', AppPaths.diary, textField: 'diary-text'),
  ScreenCase(
    'diary_saved',
    AppPaths.diary,
    after: (tester) async {
      await tester.enterText(
        find.byKey(const ValueKey('diary-text')),
        'Made-up: too much work and children care',
      );
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('diary-save')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('diary-save')));
      await tester.pumpAndSettle();
    },
  ),
  const ScreenCase('chat', AppPaths.chat, textField: 'chat-input'),
  const ScreenCase('chat_list', ChatRoutes.list),
];

Future<void> loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  // The Flutter SDK's own copy of Roboto and the Material icons.
  var dir = File(Platform.resolvedExecutable).parent;
  while (!Directory('${dir.path}/bin/cache/artifacts/material_fonts')
          .existsSync() &&
      dir.parent.path != dir.path) {
    dir = dir.parent;
  }
  final flutterRoot = dir.path;
  final material = '$flutterRoot/bin/cache/artifacts/material_fonts';
  await load('Roboto', [
    '$material/roboto-regular.ttf',
    '$material/roboto-medium.ttf',
    '$material/roboto-bold.ttf',
  ]);
  await load('MaterialIcons', ['$material/materialicons-regular.otf']);
  await load(AppTheme.urduFontFamily, ['assets/fonts/NotoNastaliqUrdu.ttf']);
}

Future<void> pumpApp(
  WidgetTester tester, {
  required String path,
  required Size size,
  required Locale locale,
  double textScale = 1.0,
  Map<String, Object?>? routes,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  final prefs = await prefsWith({});
  // The real app router. Intro and auth screens are seen logged out (so the
  // gate does not move on to Home); every other screen logged in.
  final open = path == AppPaths.intro || path.startsWith(AppPaths.login);
  final router = buildHostRouter(
    RouterGate(
      isLoggedIn: open ? () => false : null,
      introSeen: () => true,
      me: () => null,
    ),
    initialLocation: path,
  );
  addTearDown(router.dispose);
  final base = AppTheme.light(useGoogleFonts: false);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        apiClientProvider.overrideWithValue(demoBackend(routes)),
        authServiceProvider.overrideWithValue(
          FakeAuthService(loggedIn: !open, testStudent: true),
        ),
        checkinApiProvider.overrideWithValue(checkinApi()),
        diaryApiProvider.overrideWithValue(
          FakeDiaryApi(topics: ['studies', 'work', 'caregiving']),
        ),
        explanationApiProvider.overrideWithValue(FakeExplanationApi()),
        chatApiProvider.overrideWithValue(chatWithHistory()),
        voiceRecorderProvider.overrideWithValue(FakeRecorder()),
        speakerProvider.overrideWithValue(FakeSpeaker()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: base,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: router,
        builder: (context, child) {
          final latin = Localizations.localeOf(context).scriptCode == 'Latn';
          final scaled = MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          );
          return latin
              ? Directionality(textDirection: TextDirection.ltr, child: scaled)
              : scaled;
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Rectangles of everything the student can tap or type in, on screen.
List<(String, Rect)> tappables(WidgetTester tester) {
  final types = [
    FilledButton,
    OutlinedButton,
    TextButton,
    IconButton,
    FloatingActionButton,
    TextField,
    Switch,
    Chip,
    ChoiceChip,
  ];
  final out = <(String, Rect)>[];
  for (final t in types) {
    for (final e in find.byType(t).hitTestable().evaluate()) {
      final box = e.renderObject! as RenderBox;
      if (!box.hasSize || box.size.isEmpty) continue;
      var rect = box.localToGlobal(Offset.zero) & box.size;
      // Inside a scrolling list only the visible part counts (a button
      // half-scrolled out of view is clipped by the list, not covered).
      final scrollable = Scrollable.maybeOf(e);
      if (scrollable != null) {
        final vp = scrollable.context.findRenderObject()! as RenderBox;
        final view = vp.localToGlobal(Offset.zero) & vp.size;
        if (!view.overlaps(rect)) continue;
        // Horizontal cut-off is still checked on the full rect.
        rect = Rect.fromLTRB(
          rect.left,
          rect.top < view.top ? view.top : rect.top,
          rect.right,
          rect.bottom > view.bottom ? view.bottom : rect.bottom,
        );
      }
      out.add(('${e.widget.runtimeType}${e.widget.key ?? ''}', rect));
    }
  }
  return out;
}

void expectNoOverlapsAndInside(WidgetTester tester, String where) {
  final screen = Offset.zero & tester.view.physicalSize / 2.0;
  final items = tappables(tester);
  for (final (name, r) in items) {
    // Partly visible because the page scrolls is fine; cut off at the SIDES is not.
    expect(
      r.left >= -0.5 && r.right <= screen.right + 0.5,
      isTrue,
      reason: '$where: $name is cut off at the side ($r)',
    );
  }
  for (var i = 0; i < items.length; i++) {
    for (var j = i + 1; j < items.length; j++) {
      final (a, ra) = items[i];
      final (b, rb) = items[j];
      final o = ra.intersect(rb);
      if (o.width <= 1 || o.height <= 1) continue;
      // A button inside a field (e.g. the mic beside the box) or a widget
      // inside another of the list (Chip in a Chip) is not an overlap.
      if (_contains(ra, rb) || _contains(rb, ra)) continue;
      fail('$where: "$a" overlaps "$b" ($ra / $rb)');
    }
  }
}

bool _contains(Rect outer, Rect inner) =>
    outer.inflate(0.5).contains(inner.topLeft) &&
    outer.inflate(0.5).contains(inner.bottomRight);

void main() {
  setUpAll(loadFonts);

  for (final s in screens) {
    for (final (phone, size) in phones.entries.map((e) => (e.key, e.value))) {
      for (final (lang, locale) in locales.entries.map(
        (e) => (e.key, e.value),
      )) {
        final where = '${s.name} $phone $lang';
        testWidgets('layout: $where', (tester) async {
          // Real soft shadows in the pictures (tests draw black lines).
          if (screenshots) debugDisableShadows = false;
          addTearDown(() => debugDisableShadows = true);
          await pumpApp(
            tester,
            path: s.path,
            size: size,
            locale: locale,
            routes: s.routes,
          );
          await s.after?.call(tester);
          if (screenshots && phone != 'small') {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(
                '../../docs/screenshots/${s.name}_${phone}_$lang.png',
              ),
            );
          }
          debugDisableShadows = true; // must be back before the test ends
          expectNoOverlapsAndInside(tester, where);
        });
      }
    }

    testWidgets('large text (1.3×) on a small phone: ${s.name}', (
      tester,
    ) async {
      await pumpApp(
        tester,
        path: s.path,
        size: phones['small']!,
        locale: locales['en']!,
        textScale: 1.3,
        routes: s.routes,
      );
      await s.after?.call(tester);
      expectNoOverlapsAndInside(tester, '${s.name} small 1.3×');
    });

    if (s.textField != null) {
      testWidgets('keyboard does not hide the text box: ${s.name}', (
        tester,
      ) async {
        await pumpApp(
          tester,
          path: s.path,
          size: phones['small']!,
          locale: locales['ur']!,
          routes: s.routes,
        );
        await s.after?.call(tester);
        final field = find.byKey(ValueKey<String>(s.textField!));
        await tester.showKeyboard(field);
        // A 280 dp keyboard on a 568 dp phone.
        tester.view.viewInsets = const FakeViewPadding(bottom: 560);
        await tester.pumpAndSettle();
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        final r = tester.getRect(field);
        expect(
          r.top < 568 - 280,
          isTrue,
          reason: '${s.name}: the text box is under the keyboard ($r)',
        );
      });
    }
  }
}

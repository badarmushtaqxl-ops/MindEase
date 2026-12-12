import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/drafts/draft_store.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/features/diary/data/diary_api.dart';
import 'package:mindease/features/diary/data/diary_models.dart';
import 'package:mindease/core/voice/voice_recorder.dart';
import 'package:mindease/features/diary/ui/diary_screen.dart';

/// Records saves and answers like the backend would. Made-up text only.
class FakeDiaryApi implements DiaryApi {
  FakeDiaryApi({
    this.existing,
    this.safetyFlag = false,
    this.topics = const [],
    this.tooShort = false,
    this.mood,
  });

  DiaryEntry? existing;
  bool safetyFlag;
  bool tooShort;
  String? mood;
  List<String> topics;
  final created = <(String, String)>[];
  final updated = <(String, String, String)>[];
  final sources = <String>[];
  String transcript = 'kal exam hai aur neend nahi aayi';

  /// Thrown by create / update (e.g. no internet).
  ApiException? saveError;
  Object? transcribeError;
  final transcribed = <String>[];

  DiaryEntry _entry(String text, DiaryLanguage lang) => DiaryEntry(
    id: 'd-1',
    text: text,
    language: lang,
    topics: topics,
    safetyFlag: safetyFlag,
    tooShort: tooShort,
    mood: mood,
  );

  @override
  Future<DiaryEntry?> today() async => existing;

  @override
  Future<DiaryEntry> create(
    String text,
    DiaryLanguage language, {
    String source = 'text',
  }) async {
    if (saveError != null) throw saveError!;
    sources.add(source);
    created.add((text, language.apiCode));
    return _entry(text, language);
  }

  @override
  Future<DiaryEntry> update(
    String id,
    String text,
    DiaryLanguage language, {
    String source = 'text',
  }) async {
    sources.add(source);
    updated.add((id, text, language.apiCode));
    return _entry(text, language);
  }

  @override
  Future<String> transcribe(String path, DiaryLanguage language) async {
    transcribed.add(path);
    await Future<void>.delayed(const Duration(milliseconds: 100)); // the server
    if (transcribeError != null) throw transcribeError!;
    return transcript;
  }
}

class FakeRecorder implements VoiceRecorder {
  FakeRecorder({this.permission = MicPermission.granted});

  MicPermission permission;
  bool recording = false;
  final discarded = <String>[];

  @override
  Future<MicPermission> ensurePermission() async => permission;

  @override
  Future<void> start() async => recording = true;

  @override
  Future<String?> stop() async {
    recording = false;
    return '/tmp/voice-1.m4a';
  }

  @override
  Future<void> cancel() async => recording = false;

  @override
  Future<void> discard(String path) async => discarded.add(path);

  @override
  Future<void> openSettings() async {}
}

Future<void> pumpDiary(
  WidgetTester tester,
  FakeDiaryApi api, {
  FakeRecorder? recorder,
  DraftStore? drafts,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        diaryApiProvider.overrideWithValue(api),
        voiceRecorderProvider.overrideWithValue(recorder ?? FakeRecorder()),
        draftStoreProvider.overrideWithValue(drafts ?? MemoryDraftStore()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const DiaryScreen(homePath: '/home'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> writeAndSave(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('diary-text')), text);
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('diary-save')));
  await tester.pumpAndSettle();
}

void main() {
  group('draft (no internet)', () {
    final key = DiaryScreen.draftKey(DateTime.now());

    testWidgets('typed words are kept on the phone and come back', (
      tester,
    ) async {
      final drafts = MemoryDraftStore();
      await pumpDiary(tester, FakeDiaryApi(), drafts: drafts);
      await tester.tap(find.byKey(const ValueKey('diary-lang-ur_latn')));
      await tester.enterText(
        find.byKey(const ValueKey('diary-text')),
        'Aaj bohat thakan thi',
      );
      await tester.pump(const Duration(seconds: 1));
      expect(drafts.values[key], contains('Aaj bohat thakan thi'));

      // The app closed before saving: opening the diary again restores it.
      await tester.pumpWidget(const SizedBox());
      await pumpDiary(tester, FakeDiaryApi(), drafts: drafts);
      final field = tester.widget<TextField>(
        find.byKey(const ValueKey('diary-text')),
      );
      expect(field.controller!.text, 'Aaj bohat thakan thi');
      expect(find.text('We kept what you wrote earlier.'), findsOneWidget);
      final roman = tester.widget<ChoiceChip>(
        find.byKey(const ValueKey('diary-lang-ur_latn')),
      );
      expect(roman.selected, isTrue);
      await tester.pump(const Duration(seconds: 4)); // the snack goes
    });

    testWidgets('saving without internet keeps the words and says why', (
      tester,
    ) async {
      final drafts = MemoryDraftStore();
      final api = FakeDiaryApi()
        ..saveError = const ApiException(
          code: ApiException.offline,
          message: 'offline',
        );
      await pumpDiary(tester, api, drafts: drafts);
      await writeAndSave(tester, 'A long tiring day');
      expect(
        find.text(
          'No internet connection. Your work is kept on this phone. '
          'Connect and try again.',
        ),
        findsOneWidget,
      );
      expect(drafts.values[key], contains('A long tiring day'));
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('diary-text')))
            .controller!
            .text,
        'A long tiring day',
      );

      // Back online: saving works and the draft is gone.
      api.saveError = null;
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(find.byKey(const ValueKey('diary-save')));
      await tester.pumpAndSettle();
      expect(api.created, [('A long tiring day', 'en')]);
      expect(drafts.values.containsKey(key), isFalse);
    });

    testWidgets('a saved diary leaves no draft behind', (tester) async {
      final drafts = MemoryDraftStore();
      await pumpDiary(tester, FakeDiaryApi(), drafts: drafts);
      await writeAndSave(tester, 'Just a long day');
      await tester.pump(const Duration(seconds: 1));
      expect(drafts.values, isEmpty);
    });
  });

  testWidgets('saving sends the text and language, then shows topics', (
    tester,
  ) async {
    final api = FakeDiaryApi(topics: ['exams', 'sleep']);
    await pumpDiary(tester, api);
    expect(find.text('Skip diary'), findsOneWidget);
    expect(
      find.text(
        'MindEase gives general support and is not a medical diagnosis.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('diary-lang-ur_latn')));
    await writeAndSave(tester, 'Kal exam hai aur neend nahi aayi');

    expect(api.created, [('Kal exam hai aur neend nahi aayi', 'ur_latn')]);
    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
    expect(find.text('Exams'), findsOneWidget);
    expect(find.text('Sleep'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('a too-short diary is saved and says it is not in the score', (
    tester,
  ) async {
    final api = FakeDiaryApi(tooShort: true, topics: ['other']);
    await pumpDiary(tester, api);
    await writeAndSave(tester, 'ok');
    expect(find.byKey(const ValueKey('diary-too-short')), findsOneWidget);
    expect(
      find.textContaining('Your diary was too short to use in the score'),
      findsOneWidget,
    );
  });

  testWidgets(
    'a calm diary: green chip and good things, never General stress',
    (tester) async {
      final api = FakeDiaryApi(mood: 'calm', topics: ['good_mood', 'rest']);
      await pumpDiary(tester, api);
      await writeAndSave(
        tester,
        'i am soo happy today because i do nothing today just do chill',
      );
      expect(find.byKey(const ValueKey('mood-calm')), findsOneWidget);
      expect(
        find.text('No stress noticed — sounds like a calm day'),
        findsOneWidget,
      );
      expect(find.text('Good mood'), findsOneWidget);
      expect(find.text('Rest / relaxing'), findsOneWidget);
      expect(find.text('General stress'), findsNothing);
    },
  );

  testWidgets('a calm diary with no good things: only the green chip', (
    tester,
  ) async {
    await pumpDiary(tester, FakeDiaryApi(mood: 'calm', topics: []));
    await writeAndSave(tester, 'not stressed today at all');
    expect(find.byKey(const ValueKey('mood-calm')), findsOneWidget);
    expect(find.text('General stress'), findsNothing);
  });

  testWidgets('an ordinary day: grey chip, no topics', (tester) async {
    await pumpDiary(tester, FakeDiaryApi(mood: 'ordinary', topics: []));
    await writeAndSave(tester, 'went to class, had lunch, came home');
    expect(find.byKey(const ValueKey('mood-ordinary')), findsOneWidget);
    expect(
      find.text('An ordinary day — nothing stressful noticed'),
      findsOneWidget,
    );
    expect(find.text('General stress'), findsNothing);
  });

  testWidgets('a stressed diary: its topics, General stress only when none', (
    tester,
  ) async {
    await pumpDiary(tester, FakeDiaryApi(mood: 'stressed', topics: ['other']));
    await writeAndSave(tester, 'Bohat tension hai aaj');
    expect(find.text('General stress'), findsOneWidget);
    expect(find.byKey(const ValueKey('mood-calm')), findsNothing);
    expect(find.byKey(const ValueKey('mood-ordinary')), findsNothing);
  });

  testWidgets('a too-short diary shows no chips at all', (tester) async {
    await pumpDiary(tester, FakeDiaryApi(tooShort: true, topics: []));
    await writeAndSave(tester, 'ok');
    expect(find.byKey(const ValueKey('diary-topics')), findsNothing);
    expect(find.text('General stress'), findsNothing);
  });

  testWidgets('a normal diary shows no too-short note', (tester) async {
    await pumpDiary(tester, FakeDiaryApi(topics: ['exams']));
    await writeAndSave(tester, 'Kal exam hai aur neend nahi aayi');
    expect(find.byKey(const ValueKey('diary-too-short')), findsNothing);
  });

  testWidgets('new topics get labels; no topic shows General stress', (
    tester,
  ) async {
    final api = FakeDiaryApi(topics: ['studies', 'work', 'caregiving']);
    await pumpDiary(tester, api);
    await writeAndSave(tester, 'Too much work and children care');
    expect(find.text('Studies / exams'), findsOneWidget);
    expect(find.text('Work / job'), findsOneWidget);
    expect(find.text('Caring for children or relatives'), findsOneWidget);
    expect(find.text('No clear topic found.'), findsNothing);
  });

  testWidgets('a diary with no topic shows General stress', (tester) async {
    await pumpDiary(tester, FakeDiaryApi(topics: ['other']));
    await writeAndSave(tester, 'Just a long day');
    expect(find.text('General stress'), findsOneWidget);
  });

  testWidgets('an old diary with an empty topic list shows General stress', (
    tester,
  ) async {
    await pumpDiary(tester, FakeDiaryApi());
    await writeAndSave(tester, 'Just a long day');
    expect(find.text('General stress'), findsOneWidget);
  });

  testWidgets(
    'safety flag shows the help message first; only Close closes it',
    (tester) async {
      final api = FakeDiaryApi(safetyFlag: true, topics: ['exams']);
      await pumpDiary(tester, api);
      await writeAndSave(tester, 'made-up sentence that the backend flags');

      expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
      expect(
        find.text('You matter, and you do not have to face this alone.'),
        findsOneWidget,
      );
      expect(
        find.text('MindEase is not an emergency service.'),
        findsOneWidget,
      );
      // Nothing else (topics) before the help message is closed.
      expect(find.byKey(const ValueKey('diary-topics')), findsNothing);

      // Tapping outside does not close it.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('help-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
      expect(find.byKey(const ValueKey('diary-topics')), findsOneWidget);
    },
  );

  testWidgets('the help message follows the diary language (Urdu)', (
    tester,
  ) async {
    await pumpDiary(tester, FakeDiaryApi(safetyFlag: true));
    await tester.tap(find.byKey(const ValueKey('diary-lang-ur')));
    await writeAndSave(tester, 'اردو متن');
    expect(
      find.text('آپ اہم ہیں، اور آپ کو یہ اکیلے برداشت نہیں کرنا۔'),
      findsOneWidget,
    );
  });

  testWidgets('an existing entry for today is loaded and saved as an edit', (
    tester,
  ) async {
    final api = FakeDiaryApi(
      existing: const DiaryEntry(
        id: 'd-1',
        text: 'old made-up text',
        language: DiaryLanguage.en,
        topics: ['family'],
        safetyFlag: false,
      ),
    );
    await pumpDiary(tester, api);
    expect(find.text('old made-up text'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
    await writeAndSave(tester, 'new text');
    expect(api.updated, [('d-1', 'new text', 'en')]);
    expect(api.created, isEmpty);
  });

  group('voice note', () {
    testWidgets('record, timer, stop, converting, then editable text', (
      tester,
    ) async {
      final api = FakeDiaryApi(topics: ['exams']);
      final rec = FakeRecorder();
      await pumpDiary(tester, api, recorder: rec);

      await tester.tap(find.byKey(const ValueKey('diary-mic')));
      await tester.pump();
      expect(rec.recording, isTrue);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Recording… 0:03 / 2:00'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('diary-stop')));
      await tester.pump(); // "Converting…" while the server works
      expect(find.text('Converting…'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(api.transcribed, ['/tmp/voice-1.m4a']);
      expect(rec.discarded, ['/tmp/voice-1.m4a'], reason: 'audio never kept');
      final field = tester.widget<TextField>(
        find.byKey(const ValueKey('diary-text')),
      );
      expect(field.controller!.text, 'kal exam hai aur neend nahi aayi');

      // The student fixes a word, then saves: the normal diary save runs.
      await tester.enterText(
        find.byKey(const ValueKey('diary-text')),
        'kal paper hai aur neend nahi aayi',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('diary-save')));
      await tester.pumpAndSettle();
      expect(api.created.single.$1, 'kal paper hai aur neend nahi aayi');
      expect(api.sources.single, 'voice');
    });

    testWidgets('microphone refused: no recording, the student can type', (
      tester,
    ) async {
      final rec = FakeRecorder(permission: MicPermission.denied);
      await pumpDiary(tester, FakeDiaryApi(), recorder: rec);
      await tester.tap(find.byKey(const ValueKey('diary-mic')));
      await tester.pumpAndSettle();
      expect(rec.recording, isFalse);
      expect(
        find.textContaining('You can still type your diary'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('diary-text')), findsOneWidget);
    });

    testWidgets('Whisper down: clear message, file still deleted', (
      tester,
    ) async {
      final api = FakeDiaryApi()
        ..transcribeError = const ApiException(
          code: 'stt_unavailable',
          message: 'Voice is not available right now. Please type your diary instead.',
          statusCode: 503,
        );
      final rec = FakeRecorder();
      await pumpDiary(tester, api, recorder: rec);
      await tester.tap(find.byKey(const ValueKey('diary-mic')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('diary-stop')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Voice is not available right now. Please type your diary instead.',
        ),
        findsOneWidget,
      );
      expect(rec.discarded, ['/tmp/voice-1.m4a']);
      expect(find.byKey(const ValueKey('diary-mic')), findsOneWidget);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/features/diary/data/diary_api.dart';
import 'package:mindease/features/diary/data/diary_models.dart';
import 'package:mindease/features/diary/ui/diary_screen.dart';

/// Records saves and answers like the backend would. Made-up text only.
class FakeDiaryApi implements DiaryApi {
  FakeDiaryApi({
    this.existing,
    this.safetyFlag = false,
    this.topics = const [],
  });

  DiaryEntry? existing;
  bool safetyFlag;
  List<String> topics;
  final created = <(String, String)>[];
  final updated = <(String, String, String)>[];

  DiaryEntry _entry(String text, DiaryLanguage lang) => DiaryEntry(
    id: 'd-1',
    text: text,
    language: lang,
    topics: topics,
    safetyFlag: safetyFlag,
  );

  @override
  Future<DiaryEntry?> today() async => existing;

  @override
  Future<DiaryEntry> create(String text, DiaryLanguage language) async {
    created.add((text, language.apiCode));
    return _entry(text, language);
  }

  @override
  Future<DiaryEntry> update(
    String id,
    String text,
    DiaryLanguage language,
  ) async {
    updated.add((id, text, language.apiCode));
    return _entry(text, language);
  }
}

Future<void> pumpDiary(WidgetTester tester, FakeDiaryApi api) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [diaryApiProvider.overrideWithValue(api)],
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
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'dart:convert';

import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/drafts/draft_store.dart';
import 'package:mindease/core/network/network_status.dart';
import 'package:mindease/features/checkin/state/checkin_controller.dart';
import 'package:mindease/features/checkin/state/written_draft.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/features/checkin/checkin_routes.dart';
import 'package:mindease/features/checkin/data/checkin_api.dart';
import 'package:mindease/features/checkin/data/checkin_models.dart';
import 'package:mindease/features/checkin/state/question_display.dart';
import 'package:mindease/features/checkin/ui/checkin_start_screen.dart';
import 'package:mindease/features/checkin/ui/history_screen.dart';
import 'package:mindease/features/checkin/ui/question_screen.dart';
import 'package:mindease/features/checkin/ui/result_placeholder_screen.dart';
import 'package:mindease/features/checkin/ui/review_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef SavedAnswer = ({String id, String qid, int option, String lang});

/// Made-up check-in with 10 questions; records every saved answer.
class FakeCheckinApi implements CheckinApi {
  FakeCheckinApi({
    this.answers = const {},
    this.failSaves = false,
    this.failCode = ApiException.network,
    this.diary,
    this.suggestion = const OptionSuggestion(safetyFlag: false, option: 4),
  });

  final Map<String, int> answers;
  final TodayDiaryPreview? diary;
  bool failSaves;

  /// network_error / offline = no connection (the answer is kept on the
  /// phone); any other code = the server refused it.
  String failCode;
  OptionSuggestion suggestion;
  int submitCalls = 0;
  final saved = <SavedAnswer>[];

  /// written_text sent with each save (null = a plain tap).
  final writtenSent = <String?>[];
  final suggestCalls = <String>[];

  static Texts q(int n) =>
      Texts(en: 'EN question $n', ur: 'اردو سوال $n', urLatn: 'Roman sawal $n');

  @override
  Future<Checkin> startToday() async => Checkin(
    assessmentId: 'a-1',
    language: QuestionLanguage.en,
    questions: [
      for (var i = 1; i <= 10; i++)
        CheckinQuestion(position: i, id: 'Q$i', area: 'A', text: q(i)),
    ],
    options: const [
      AnswerOption(
        value: 1,
        label: Texts(en: 'Never', ur: 'کبھی نہیں', urLatn: 'Kabhi nahin'),
      ),
      AnswerOption(
        value: 2,
        label: Texts(en: 'Rarely', ur: 'بہت کم', urLatn: 'Bohat kam'),
      ),
      AnswerOption(
        value: 3,
        label: Texts(en: 'Sometimes', ur: 'کبھی کبھی', urLatn: 'Kabhi kabhi'),
      ),
      AnswerOption(
        value: 4,
        label: Texts(en: 'Often', ur: 'اکثر', urLatn: 'Aksar'),
      ),
      AnswerOption(
        value: 5,
        label: Texts(en: 'Very Often', ur: 'بہت اکثر', urLatn: 'Bohat aksar'),
      ),
    ],
    answers: answers,
  );

  @override
  Future<void> saveAnswer({
    required String assessmentId,
    required String questionId,
    required int option,
    required QuestionLanguage shownLanguage,
    String? writtenText,
  }) async {
    writtenSent.add(writtenText);
    if (failSaves) {
      throw ApiException(code: failCode, message: 'not saved');
    }
    saved.add((
      id: assessmentId,
      qid: questionId,
      option: option,
      lang: shownLanguage.apiCode,
    ));
  }

  @override
  Future<QuestionnaireResult> questionnaire(String assessmentId) async =>
      QuestionnaireResult(
        assessmentId: assessmentId,
        qScore: 72.5,
        raw: 29,
        level: StressLevel.high,
      );

  @override
  Future<QuestionnaireResult> submit(String assessmentId) {
    submitCalls++;
    return questionnaire(assessmentId);
  }

  @override
  Future<TodayDiaryPreview?> todayDiary() async => diary;

  @override
  Future<OptionSuggestion> suggest(
    String assessmentId,
    String questionId,
    String text,
  ) async {
    suggestCalls.add(text);
    return suggestion;
  }

  TodayStatus todayStatus = const TodayStatus(
    status: CheckinStatus.notStarted,
    assessmentId: null,
    answered: 0,
    total: 10,
  );

  @override
  Future<TodayStatus> today() async => todayStatus;

  int againCalls = 0;

  @override
  Future<Checkin> startAgain() async {
    againCalls++;
    return startToday();
  }

  List<HistoryItem> historyItems = const [];

  @override
  Future<List<HistoryItem>> history() async => historyItems;
}

Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen,
  FakeCheckinApi api, {
  Map<String, Object> prefs = const {},
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final p = await prefsWith(prefs);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(p),
        checkinApiProvider.overrideWithValue(api),
        ...overrides,
      ],
      child: MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// No real network check in tests: always online, server up.
class FakeProbe implements NetworkProbe {
  @override
  Stream<bool> get networkChanges => const Stream.empty();

  @override
  Future<bool> hasNetwork() async => true;

  @override
  Future<bool> serverUp() async => true;
}

Finder inSwitch(String label) => find.descendant(
  of: find.byKey(const ValueKey('language-switch')),
  matching: find.text(label),
);

TextDirection directionOf(WidgetTester tester, Finder text) =>
    Directionality.of(tester.element(text));

void main() {
  group('language switch', () {
    testWidgets('EN → اردو → Roman changes the question and answers at once', (
      tester,
    ) async {
      await pumpScreen(tester, const QuestionScreen(), FakeCheckinApi());
      expect(find.text('EN question 1'), findsOneWidget);
      expect(find.text('Often'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      await tester.tap(inSwitch('اردو'));
      await tester.pumpAndSettle();
      expect(find.text('اردو سوال 1'), findsOneWidget);
      expect(find.text('EN question 1'), findsNothing);
      expect(find.text('اکثر'), findsOneWidget);
      expect(
        find.text('آگے'),
        findsOneWidget,
        reason: 'buttons follow the language',
      );
      final urdu = find.text('اردو سوال 1');
      expect(directionOf(tester, urdu), TextDirection.rtl);
      expect(
        tester.widget<Text>(urdu).style?.fontFamily,
        AppTheme.urduFontFamily,
      );

      await tester.tap(inSwitch('Roman'));
      await tester.pumpAndSettle();
      expect(find.text('Roman sawal 1'), findsOneWidget);
      expect(find.text('Aksar'), findsOneWidget);
      expect(
        directionOf(tester, find.text('Roman sawal 1')),
        TextDirection.ltr,
      );
    });

    testWidgets('the chosen language is remembered on the device', (
      tester,
    ) async {
      await pumpScreen(tester, const QuestionScreen(), FakeCheckinApi());
      await tester.tap(inSwitch('Roman'));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(QuestionDisplayController.languageKey), 'ur_latn');
    });

    testWidgets('a saved choice is used when the screen opens', (tester) async {
      await pumpScreen(
        tester,
        const QuestionScreen(),
        FakeCheckinApi(),
        prefs: {QuestionDisplayController.languageKey: 'ur'},
      );
      expect(find.text('اردو سوال 1'), findsOneWidget);
    });

    testWidgets('"Show all three" shows the question in all three languages', (
      tester,
    ) async {
      await pumpScreen(tester, const QuestionScreen(), FakeCheckinApi());
      expect(find.text('اردو سوال 1'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('show-all-three')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('question-all-three')), findsOneWidget);
      expect(find.text('EN question 1'), findsOneWidget);
      expect(find.text('اردو سوال 1'), findsOneWidget);
      expect(find.text('Roman sawal 1'), findsOneWidget);
      expect(directionOf(tester, find.text('اردو سوال 1')), TextDirection.rtl);
      expect(
        directionOf(tester, find.text('Roman sawal 1')),
        TextDirection.ltr,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(QuestionDisplayController.showAllKey), isTrue);

      await tester.tap(find.byKey(const ValueKey('show-all-three')));
      await tester.pumpAndSettle();
      expect(find.text('اردو سوال 1'), findsNothing);
      expect(find.text('EN question 1'), findsOneWidget);
    });
  });

  group('answers', () {
    testWidgets('tapping an answer sends it to the backend at once', (
      tester,
    ) async {
      final api = FakeCheckinApi();
      await pumpScreen(tester, const QuestionScreen(), api);
      expect(find.text('1 / 10'), findsOneWidget);
      final next = find.byKey(const ValueKey('next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNull);

      await tester.tap(find.byKey(const ValueKey('answer-4')));
      await tester.pumpAndSettle();
      expect(api.saved, [(id: 'a-1', qid: 'Q1', option: 4, lang: 'en')]);
      expect(tester.widget<FilledButton>(next).onPressed, isNotNull);

      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('2 / 10'), findsOneWidget);
      expect(find.text('EN question 2'), findsOneWidget);

      // The language the question was shown in is saved with the answer.
      await tester.tap(inSwitch('اردو'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('answer-2')));
      await tester.pumpAndSettle();
      expect(api.saved.last, (id: 'a-1', qid: 'Q2', option: 2, lang: 'ur'));

      await tester.tap(find.text('پیچھے')); // Back
      await tester.pumpAndSettle();
      expect(find.text('1 / 10'), findsOneWidget);
    });

    testWidgets('a refused save is undone and the student is told', (
      tester,
    ) async {
      final api = FakeCheckinApi(failSaves: true, failCode: 'not_allowed');
      await pumpScreen(tester, const QuestionScreen(), api);
      await tester.tap(find.byKey(const ValueKey('answer-3')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Your answer was not saved. Please check your connection and try again.',
        ),
        findsOneWidget,
      );
      final next = find.byKey(const ValueKey('next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
    });

    testWidgets('a resumed check-in opens at the first unanswered question', (
      tester,
    ) async {
      final api = FakeCheckinApi(answers: {'Q1': 2, 'Q2': 5});
      await pumpScreen(tester, const QuestionScreen(), api);
      expect(find.text('3 / 10'), findsOneWidget);
    });
  });

  group('no internet', () {
    const draftKey = 'checkin.a-1';
    const offlineText =
        'No internet connection. Your work is kept on this phone. '
        'Connect and try again.';

    ProviderContainer containerOf(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(QuestionScreen)));

    testWidgets('the answer stays, is kept on the phone and sent later', (
      tester,
    ) async {
      final drafts = MemoryDraftStore();
      final api = FakeCheckinApi(failSaves: true);
      await pumpScreen(
        tester,
        const QuestionScreen(),
        api,
        overrides: [
          draftStoreProvider.overrideWithValue(drafts),
          networkProbeProvider.overrideWithValue(FakeProbe()),
        ],
      );
      await tester.tap(find.byKey(const ValueKey('answer-3')));
      await tester.pumpAndSettle();
      expect(find.text(offlineText), findsOneWidget);
      // Not undone: the student can go on.
      final next = find.byKey(const ValueKey('next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
      final kept = jsonDecode(drafts.values[draftKey]!) as Map;
      expect(kept['answers'], {
        'Q1': {'o': 3, 'l': 'en'},
      });

      // The network comes back: the kept answer is sent, the draft goes.
      api.failSaves = false;
      final net = containerOf(tester).read(networkStatusProvider.notifier);
      net.setForTest(NetworkStatus.offline);
      net.setForTest(NetworkStatus.online);
      await tester.pumpAndSettle();
      expect(api.saved.map((a) => (a.qid, a.option)), [('Q1', 3)]);
      expect(drafts.values.containsKey(draftKey), isFalse);
      expect(
        containerOf(tester).read(checkinControllerProvider).value!.waiting,
        isEmpty,
      );
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('kept answers and written words come back on opening', (
      tester,
    ) async {
      final drafts = MemoryDraftStore()
        ..values[draftKey] = jsonEncode({
          'answers': {
            'Q1': {'o': 4, 'l': 'ur'},
          },
          'written': {'Q2': 'Raat ko neend nahi aati'},
        });
      final api = FakeCheckinApi(failSaves: true);
      await pumpScreen(
        tester,
        const QuestionScreen(),
        api,
        overrides: [
          draftStoreProvider.overrideWithValue(drafts),
          networkProbeProvider.overrideWithValue(FakeProbe()),
        ],
      );
      expect(find.text('2 / 10'), findsOneWidget);
      final c = containerOf(tester);
      final session = c.read(checkinControllerProvider).value!;
      expect(session.answers['Q1'], 4);
      expect(session.waiting, {'Q1'});
      expect(
        c.read(writtenDraftsProvider)['Q2']!.text,
        'Raat ko neend nahi aati',
      );
      await tester.pump(const Duration(seconds: 1));
    });

    test(
      'submit sends kept answers first; still offline → nothing lost',
      () async {
        final drafts = MemoryDraftStore()
          ..values[draftKey] = jsonEncode({
            'answers': {
              'Q10': {'o': 2, 'l': 'en'},
            },
          });
        final api = FakeCheckinApi(
          answers: {for (var i = 1; i <= 9; i++) 'Q$i': 3},
          failSaves: true,
        );
        final c = ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            checkinApiProvider.overrideWithValue(api),
            draftStoreProvider.overrideWithValue(drafts),
            networkProbeProvider.overrideWithValue(FakeProbe()),
          ],
        );
        addTearDown(c.dispose);
        final s = await c.read(checkinControllerProvider.future);
        expect(s.allAnswered, isTrue);
        final ctl = c.read(checkinControllerProvider.notifier);

        await expectLater(
          ctl.submit(),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'offline')),
        );
        expect(api.submitCalls, 0);
        expect(drafts.values.containsKey(draftKey), isTrue);

        api.failSaves = false;
        await ctl.submit();
        expect(api.saved.map((a) => (a.qid, a.option)), [('Q10', 2)]);
        expect(api.submitCalls, 1);
        expect(drafts.values, isEmpty);
      },
    );
  });

  group('written answers', () {
    Future<void> writeAndAsk(WidgetTester tester, String words) async {
      await tester.tap(find.byKey(const ValueKey('write-instead')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('written-text')), words);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('get-suggestion')));
      await tester.pumpAndSettle();
    }

    testWidgets('Confirm saves the suggested option with the own words', (
      tester,
    ) async {
      final api = FakeCheckinApi(); // suggests 4 Often
      await pumpScreen(tester, const QuestionScreen(), api);
      await writeAndAsk(tester, 'Har waqt tension rehti hai');
      expect(api.suggestCalls, ['Har waqt tension rehti hai']);
      expect(
        api.saved,
        isEmpty,
        reason: 'a suggestion is never saved by itself',
      );
      expect(find.text('Suggested: Often'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('suggest-confirm')));
      await tester.pumpAndSettle();
      expect(api.saved.single.option, 4);
      expect(api.writtenSent.single, 'Har waqt tension rehti hai');
      expect(find.byKey(const ValueKey('written-saved')), findsOneWidget);
    });

    testWidgets('Change lets the student pick; the CHOSEN option is saved', (
      tester,
    ) async {
      final api = FakeCheckinApi();
      await pumpScreen(tester, const QuestionScreen(), api);
      await writeAndAsk(tester, 'kabhi kabhi');
      await tester.tap(find.byKey(const ValueKey('suggest-change')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pick-option')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('answer-2')));
      await tester.pumpAndSettle();
      expect(api.saved.single.option, 2); // not the suggested 4
      expect(api.writtenSent.single, 'kabhi kabhi');
    });

    testWidgets('safety words open the help sheet before the suggestion', (
      tester,
    ) async {
      final api = FakeCheckinApi(
        suggestion: const OptionSuggestion(safetyFlag: true, option: 5),
      );
      await pumpScreen(tester, const QuestionScreen(), api);
      await writeAndAsk(tester, 'made-up sentence the backend flags');
      expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('suggested-text')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('help-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
      expect(find.text('Suggested: Very Often'), findsOneWidget);
    });

    testWidgets('model missing: the student is asked to pick an option', (
      tester,
    ) async {
      final api = FakeCheckinApi(
        suggestion: const OptionSuggestion(safetyFlag: false, option: null),
      );
      await pumpScreen(tester, const QuestionScreen(), api);
      await writeAndAsk(tester, 'pata nahi');
      expect(
        find.text('Please tap the option that fits best.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('suggest-confirm')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('answer-3')));
      await tester.pumpAndSettle();
      expect(api.saved.single.option, 3);
      expect(api.writtenSent.single, 'pata nahi');
    });

    testWidgets('a plain tap sends no written text', (tester) async {
      final api = FakeCheckinApi();
      await pumpScreen(tester, const QuestionScreen(), api);
      await tester.tap(find.byKey(const ValueKey('answer-5')));
      await tester.pumpAndSettle();
      expect(api.writtenSent.single, isNull);
    });
  });

  testWidgets('review blocks Submit until all 10 are answered', (tester) async {
    final api = FakeCheckinApi(
      answers: {for (var i = 1; i <= 9; i++) 'Q$i': 3},
    );
    await pumpScreen(tester, const ReviewScreen(), api);
    expect(find.text('Not answered'), findsOneWidget);
    expect(find.text('Please answer all 10 questions first.'), findsOneWidget);
    final submit = find.byKey(const ValueKey('submit'));
    expect(
      tester
          .widget<FilledButton>(
            find.descendant(of: submit, matching: find.byType(FilledButton)),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('review shows the diary of today with its topics', (
    tester,
  ) async {
    final api = FakeCheckinApi(
      answers: {for (var i = 1; i <= 10; i++) 'Q$i': 3},
      diary: const TodayDiaryPreview(
        text: 'Made-up diary: kal exam hai',
        topics: ['exams', 'sleep'],
      ),
    );
    await pumpScreen(tester, const ReviewScreen(), api);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('review-diary')),
      300,
    );
    expect(find.text('Made-up diary: kal exam hai'), findsOneWidget);
    expect(find.text('Exams'), findsOneWidget);
    expect(find.text('Sleep'), findsOneWidget);
  });

  testWidgets('review offers to write a diary when there is none', (
    tester,
  ) async {
    await pumpScreen(tester, const ReviewScreen(), FakeCheckinApi());
    await tester.scrollUntilVisible(find.text('Write diary'), 300);
    expect(find.text('Write diary'), findsOneWidget);
  });

  testWidgets('attempt result shows Q, its level and the note', (tester) async {
    await pumpScreen(
      tester,
      const ResultPlaceholderScreen(assessmentId: 'a-1', homePath: '/home'),
      FakeCheckinApi(),
    );
    expect(find.text('72.5'), findsOneWidget); // questionnaire alone
    expect(find.text('High'), findsOneWidget);
    expect(
      find.text(
        'MindEase gives general support and is not a medical diagnosis.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('done for today: Take it again starts a new attempt', (
    tester,
  ) async {
    final api = FakeCheckinApi()
      ..todayStatus = const TodayStatus(
        status: CheckinStatus.submitted,
        assessmentId: 'a-2',
        answered: 10,
        total: 10,
        submittedToday: 2,
        dayResultId: 'a-2',
      );
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final p = await prefsWith({});
    final router = GoRouter(
      initialLocation: CheckinRoutes.start,
      routes: [
        GoRoute(
          path: CheckinRoutes.start,
          builder: (_, _) => const CheckinStartScreen(),
        ),
        GoRoute(
          path: CheckinRoutes.questions,
          builder: (_, _) => const Scaffold(body: Text('questions page')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(p),
          checkinApiProvider.overrideWithValue(api),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(useGoogleFonts: false),
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Done for today'), findsOneWidget);
    expect(find.text('Finished today: 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('checkin-history')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('checkin-again')));
    await tester.pumpAndSettle();
    expect(api.againCalls, 1);
    expect(find.text('questions page'), findsOneWidget);
  });

  testWidgets('my past check-ins lists every attempt and marks the one that '
      'counts', (tester) async {
    final api = FakeCheckinApi()
      ..historyItems = [
        HistoryItem(
          assessmentId: 'a-2',
          submittedAt: DateTime(2026, 12, 1, 15, 30),
          attempt: 2,
          qScore: 72.5,
          level: StressLevel.high,
          countsForDay: true,
        ),
        HistoryItem(
          assessmentId: 'a-1',
          submittedAt: DateTime(2026, 12, 1, 9, 5),
          attempt: 1,
          qScore: 25,
          level: StressLevel.low,
          countsForDay: false,
        ),
      ];
    await pumpScreen(tester, const HistoryScreen(), api);
    expect(find.text('Attempt 2 · Q 72.5'), findsOneWidget);
    expect(find.text('Attempt 1 · Q 25'), findsOneWidget);
    expect(find.text('Counts for this day'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.textContaining('3:30'), findsOneWidget);
  });

  test('scores show without a needless .0', () {
    expect(ResultPlaceholderScreen.formatScore(75), '75');
    expect(ResultPlaceholderScreen.formatScore(72.5), '72.5');
    expect(ResultPlaceholderScreen.formatScore(69.75), '69.75');
    expect(ResultPlaceholderScreen.formatScore(67.49), '67.49'); // not "67.5"
    expect(ResultPlaceholderScreen.formatScore(0), '0');
  });
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/features/chat/data/chat_api.dart';
import 'package:mindease/features/chat/data/chat_models.dart';
import 'package:mindease/features/chat/ui/chat_screen.dart';

/// Answers like the backend would. Made-up text only.
class FakeChatApi implements ChatApi {
  FakeChatApi({this.history = const []});

  List<ChatMessage> history;
  bool showHelp = false;
  bool suggestCounselor = false;
  Object? error;
  Completer<void>? gate; // hold the reply to see the typing dots
  final sent = <(String, String)>[]; // (text, language)
  final consent = <bool>[];
  var _n = 0;

  ChatMessage _m(String role, String text) => ChatMessage(
    id: 'm${_n++}',
    role: role,
    content: text,
    safetyFlag: false,
    aiGenerated: role == 'assistant',
  );

  @override
  Future<List<ChatSession>> sessions() async => [
    const ChatSession(id: 's1', title: 't', useResult: false),
  ];

  @override
  Future<ChatSession> open(String id) async =>
      ChatSession(id: id, title: 't', useResult: false, messages: history);

  @override
  Future<ChatSession> create({bool useResult = false}) async =>
      const ChatSession(id: 's2', title: '', useResult: false);

  @override
  Future<ChatSession> setUseResult(String id, bool useResult) async {
    consent.add(useResult);
    return ChatSession(id: id, title: 't', useResult: useResult);
  }

  @override
  Future<SendResult> send(String id, String text, String language) async {
    sent.add((text, language));
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    return SendResult(
      message: _m('user', text),
      reply: showHelp ? null : _m('assistant', 'Reply to: $text'),
      showHelp: showHelp,
      suggestCounselor: suggestCounselor || showHelp,
    );
  }
}

Future<void> pumpChat(
  WidgetTester tester,
  FakeChatApi api, {
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [chatApiProvider.overrideWithValue(api)],
      child: MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ChatScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('chat-input')), text);
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('chat-send')));
}

void main() {
  testWidgets('history reloads, replies are labelled AI-generated', (
    tester,
  ) async {
    final api = FakeChatApi(
      history: [
        const ChatMessage(
          id: 'a',
          role: 'user',
          content: 'Exams tomorrow',
          safetyFlag: false,
          aiGenerated: false,
        ),
        const ChatMessage(
          id: 'b',
          role: 'assistant',
          content: 'That sounds stressful.',
          safetyFlag: false,
          aiGenerated: true,
        ),
      ],
    );
    await pumpChat(tester, api);
    expect(find.text('Exams tomorrow'), findsOneWidget);
    expect(find.text('That sounds stressful.'), findsOneWidget);
    expect(find.text('AI-generated'), findsOneWidget);
    expect(
      find.text(
        'MindEase gives general support and is not a medical diagnosis.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('chat-counselor')), findsOneWidget);
  });

  testWidgets('sending shows the typing dots, then the reply', (tester) async {
    final api = FakeChatApi()..gate = Completer<void>();
    await pumpChat(tester, api);
    await type(tester, 'I feel tired');
    await tester.pump();
    expect(find.byKey(const ValueKey('chat-typing')), findsOneWidget);
    api.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-typing')), findsNothing);
    expect(find.text('I feel tired'), findsOneWidget);
    expect(find.text('Reply to: I feel tired'), findsOneWidget);
    expect(api.sent.single, ('I feel tired', 'en'));
  });

  testWidgets('the reply language follows the app (Roman Urdu)', (
    tester,
  ) async {
    final api = FakeChatApi();
    await pumpChat(
      tester,
      api,
      locale: const Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn'),
    );
    await type(tester, 'kal exam hai');
    await tester.pumpAndSettle();
    expect(api.sent.single.$2, 'ur_latn');
    expect(find.text('AI ka likha hua'), findsOneWidget);
  });

  testWidgets('danger: the help message comes first, then the counselor tip', (
    tester,
  ) async {
    final api = FakeChatApi()..showHelp = true;
    await pumpChat(tester, api);
    await type(tester, 'made-up danger text');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
    // The bubble is added only after the help message is closed.
    expect(find.text('made-up danger text'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('help-close')));
    await tester.pumpAndSettle();
    expect(find.text('made-up danger text'), findsOneWidget);
    expect(find.text('AI-generated'), findsNothing); // no AI reply
    expect(
      find.byKey(const ValueKey('chat-suggest-counselor')),
      findsOneWidget,
    );
  });

  testWidgets('AI busy: the text is kept and a friendly message shows', (
    tester,
  ) async {
    final api = FakeChatApi()
      ..error = const ApiException(
        code: 'ai_busy',
        message: 'busy',
        statusCode: 503,
      );
    await pumpChat(tester, api);
    await type(tester, 'please keep me');
    await tester.pumpAndSettle();
    expect(
      find.text('The assistant is busy, please try again in a minute.'),
      findsOneWidget,
    );
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('chat-input')),
    );
    expect(field.controller!.text, 'please keep me');
  });

  testWidgets('daily limit shows its own message', (tester) async {
    final api = FakeChatApi()
      ..error = const ApiException(
        code: 'chat_limit',
        message: 'x',
        statusCode: 429,
      );
    await pumpChat(tester, api);
    await type(tester, 'hello');
    await tester.pumpAndSettle();
    expect(find.textContaining("today's chat limit"), findsOneWidget);
  });

  testWidgets('the consent switch is saved', (tester) async {
    final api = FakeChatApi();
    await pumpChat(tester, api);
    await tester.tap(find.byKey(const ValueKey('chat-use-result')));
    await tester.pumpAndSettle();
    expect(api.consent, [true]);
  });

  test('app language → API code', () {
    expect(chatLanguageCode('en', null), 'en');
    expect(chatLanguageCode('ur', null), 'ur');
    expect(chatLanguageCode('ur', 'Latn'), 'ur_latn');
  });
}

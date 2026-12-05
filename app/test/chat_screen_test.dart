import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/routing/app_paths.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/core/voice/speaker.dart';
import 'package:mindease/core/voice/voice_recorder.dart';
import 'package:mindease/features/chat/chat_routes.dart';
import 'package:mindease/features/chat/data/chat_api.dart';
import 'package:mindease/features/chat/data/chat_models.dart';

/// Answers like the backend would. Made-up text only.
class FakeChatApi implements ChatApi {
  FakeChatApi({this.history = const [], List<ChatSession>? chats})
    : chats =
          chats ?? [const ChatSession(id: 's1', title: 't', useResult: false)];

  List<ChatMessage> history;

  /// "My chats" (newest first).
  List<ChatSession> chats;
  final opened = <String>[];
  final deleted = <String>[];
  final sources = <String>[];
  String transcript = 'kal exam hai';
  Object? voiceError;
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
  Future<List<ChatSession>> sessions() async => [...chats];

  @override
  Future<ChatSession> open(String id) async {
    opened.add(id);
    return ChatSession(
      id: id,
      title: 't',
      useResult: false,
      messages: id == 's1'
          ? history
          : [_m('user', 'old chat $id'), _m('assistant', 'old reply $id')],
    );
  }

  @override
  Future<void> delete(String id) async {
    deleted.add(id);
    chats = [
      for (final c in chats)
        if (c.id != id) c,
    ];
  }

  @override
  Future<String> transcribe(String path, String language) async {
    if (voiceError != null) throw voiceError!;
    return transcript;
  }

  @override
  Future<ChatSession> create({bool useResult = false}) async =>
      const ChatSession(id: 's2', title: '', useResult: false);

  @override
  Future<ChatSession> setUseResult(String id, bool useResult) async {
    consent.add(useResult);
    return ChatSession(id: id, title: 't', useResult: useResult);
  }

  @override
  Future<SendResult> send(
    String id,
    String text,
    String language, {
    String source = 'text',
  }) async {
    sent.add((text, language));
    sources.add(source);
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
    return '/tmp/chat-voice.m4a';
  }

  @override
  Future<void> cancel() async => recording = false;

  @override
  Future<void> discard(String path) async => discarded.add(path);

  @override
  Future<void> openSettings() async {}
}

class FakeSpeaker implements Speaker {
  FakeSpeaker({this.hasVoice = true});

  bool hasVoice;
  final spoken = <String>[];
  int stops = 0;

  @override
  Future<SpeakResult> speak(String text) async {
    if (!hasVoice) return SpeakResult.noVoice;
    spoken.add(text);
    return SpeakResult.spoken;
  }

  @override
  Future<void> stop() async => stops++;
}

Future<void> pumpChat(
  WidgetTester tester,
  FakeChatApi api, {
  Locale locale = const Locale('en'),
  FakeRecorder? recorder,
  FakeSpeaker? speaker,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(initialLocation: AppPaths.chat, routes: chatRoutes());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        chatApiProvider.overrideWithValue(api),
        voiceRecorderProvider.overrideWithValue(recorder ?? FakeRecorder()),
        speakerProvider.overrideWithValue(speaker ?? FakeSpeaker()),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(useGoogleFonts: false),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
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

  testWidgets('My chats: open an old chat and continue it', (tester) async {
    final api = FakeChatApi(
      chats: [
        const ChatSession(id: 's1', title: 'Exams tomorrow', useResult: false),
        const ChatSession(id: 's0', title: 'Career help', useResult: false),
      ],
    );
    await pumpChat(tester, api);
    await tester.tap(find.byKey(const ValueKey('chat-my-chats')));
    await tester.pumpAndSettle();
    expect(find.text('My chats'), findsOneWidget);
    expect(find.text('Exams tomorrow'), findsOneWidget);
    expect(find.text('Career help'), findsOneWidget);

    await tester.tap(find.text('Career help'));
    await tester.pumpAndSettle();
    expect(api.opened.last, 's0');
    expect(find.text('old chat s0'), findsOneWidget);
    expect(find.text('old reply s0'), findsOneWidget);

    // Continuing: the next message goes to the opened chat.
    await type(tester, 'and what about interviews?');
    await tester.pumpAndSettle();
    expect(find.text('Reply to: and what about interviews?'), findsOneWidget);
  });

  testWidgets('My chats: delete asks first, then removes the chat', (
    tester,
  ) async {
    final api = FakeChatApi(
      chats: [
        const ChatSession(id: 's1', title: 'Exams tomorrow', useResult: false),
        const ChatSession(id: 's0', title: 'Career help', useResult: false),
      ],
    );
    await pumpChat(tester, api);
    await tester.tap(find.byKey(const ValueKey('chat-my-chats')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chat-delete-s0')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Delete this chat?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-delete-yes')));
    await tester.pumpAndSettle();
    expect(api.deleted, ['s0']);
    expect(find.text('Career help'), findsNothing);
    expect(find.text('Exams tomorrow'), findsOneWidget);
  });

  testWidgets('My chats: New chat starts an empty chat', (tester) async {
    final api = FakeChatApi(
      history: [
        const ChatMessage(
          id: 'a',
          role: 'user',
          content: 'old words',
          safetyFlag: false,
          aiGenerated: false,
        ),
      ],
    );
    await pumpChat(tester, api);
    expect(find.text('old words'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-my-chats')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chat-list-new')));
    await tester.pumpAndSettle();
    expect(find.text('old words'), findsNothing);
  });

  testWidgets('mic: speech becomes editable text, sent as a voice message', (
    tester,
  ) async {
    final recorder = FakeRecorder();
    final api = FakeChatApi()..transcript = 'kal exam hai';
    await pumpChat(tester, api, recorder: recorder);
    await tester.tap(find.byKey(const ValueKey('chat-mic')));
    await tester.pump();
    expect(recorder.recording, isTrue);
    expect(find.byKey(const ValueKey('chat-mic-timer')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-mic-stop')));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('chat-input')),
    );
    expect(field.controller!.text, 'kal exam hai');
    expect(find.textContaining('Check the text'), findsOneWidget);
    expect(recorder.discarded, ['/tmp/chat-voice.m4a']); // audio not kept
    expect(api.sent, isEmpty); // not sent until the student taps Send

    // The student fixes a word, then sends.
    await type(tester, 'kal mera exam hai');
    await tester.pumpAndSettle();
    expect(api.sent.single.$1, 'kal mera exam hai');
    expect(api.sources.single, 'voice');
  });

  testWidgets('mic refused: a message, and typing still works', (tester) async {
    final api = FakeChatApi();
    await pumpChat(
      tester,
      api,
      recorder: FakeRecorder(permission: MicPermission.denied),
    );
    await tester.tap(find.byKey(const ValueKey('chat-mic')));
    await tester.pumpAndSettle();
    expect(find.textContaining('needs the microphone'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // the message goes away
    await tester.pumpAndSettle();
    await type(tester, 'typed instead');
    await tester.pumpAndSettle();
    expect(api.sources.single, 'text');
  });

  testWidgets('speaker reads a reply aloud; tap again stops', (tester) async {
    final speaker = FakeSpeaker();
    final api = FakeChatApi();
    await pumpChat(tester, api, speaker: speaker);
    await type(tester, 'How do I plan my week?');
    await tester.pumpAndSettle();
    final listen = find.byTooltip('Read aloud');
    expect(listen, findsOneWidget); // only on the AI reply, not on mine
    await tester.tap(listen);
    await tester.pumpAndSettle();
    expect(speaker.spoken, ['Reply to: How do I plan my week?']);
    await tester.tap(find.byTooltip('Stop reading'));
    await tester.pumpAndSettle();
    expect(speaker.stops, 1);
  });

  testWidgets('speaker without a voice for the language says so', (
    tester,
  ) async {
    final api = FakeChatApi();
    await pumpChat(tester, api, speaker: FakeSpeaker(hasVoice: false));
    await type(tester, 'سلام');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Read aloud'));
    await tester.pumpAndSettle();
    expect(find.textContaining('no voice for this language'), findsOneWidget);
  });

  test('voice language: Urdu script → Urdu voice, Latin → English voice', () {
    expect(voiceLanguagesFor('آج کیسا دن تھا').first, 'ur-PK');
    expect(voiceLanguagesFor('aaj kaisa din tha').first, 'en-IN');
    expect(voiceLanguagesFor('How was your day?'), contains('en-US'));
  });

  test('app language → API code', () {
    expect(chatLanguageCode('en', null), 'en');
    expect(chatLanguageCode('ur', null), 'ur');
    expect(chatLanguageCode('ur', 'Latn'), 'ur_latn');
  });
}

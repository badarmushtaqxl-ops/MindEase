/// M7 chatbot models (backend: app/modules/chat/schemas.py).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.safetyFlag,
    required this.aiGenerated,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    role: j['role'] as String,
    content: j['content'] as String,
    safetyFlag: j['safety_flag'] as bool? ?? false,
    aiGenerated: j['ai_generated'] as bool? ?? false,
  );

  final String id;
  final String role; // user | assistant
  final String content;
  final bool safetyFlag;
  final bool aiGenerated;

  bool get fromStudent => role == 'user';
}

class ChatSession {
  const ChatSession({
    required this.id,
    required this.title,
    required this.useResult,
    this.messages = const [],
    this.updatedAt,
  });

  factory ChatSession.fromJson(Map<String, dynamic> j) => ChatSession(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    useResult: j['use_result'] as bool? ?? false,
    updatedAt: DateTime.tryParse(j['updated_at'] as String? ?? '')?.toLocal(),
    messages: [
      for (final m in (j['messages'] as List? ?? const []))
        ChatMessage.fromJson(Map<String, dynamic>.from(m as Map)),
    ],
  );

  final String id;
  final String title;
  final bool useResult;
  final List<ChatMessage> messages;

  /// Last activity (for "My chats"); null in tests that do not set it.
  final DateTime? updatedAt;

  ChatSession copyWith({bool? useResult, List<ChatMessage>? messages}) =>
      ChatSession(
        id: id,
        title: title,
        useResult: useResult ?? this.useResult,
        messages: messages ?? this.messages,
        updatedAt: updatedAt,
      );
}

class SendResult {
  const SendResult({
    required this.message,
    required this.reply,
    required this.showHelp,
    required this.suggestCounselor,
  });

  factory SendResult.fromJson(Map<String, dynamic> j) => SendResult(
    message: ChatMessage.fromJson(
      Map<String, dynamic>.from(j['message'] as Map),
    ),
    reply: j['reply'] == null
        ? null
        : ChatMessage.fromJson(Map<String, dynamic>.from(j['reply'] as Map)),
    showHelp: j['show_help'] as bool,
    suggestCounselor: j['suggest_counselor'] as bool,
  );

  final ChatMessage message;

  /// null when the safety check fired (the text never went to the AI).
  final ChatMessage? reply;
  final bool showHelp;
  final bool suggestCounselor;
}

/// The app's language → the API code (en / ur / ur_latn).
String chatLanguageCode(String languageCode, String? scriptCode) =>
    languageCode == 'ur' ? (scriptCode == 'Latn' ? 'ur_latn' : 'ur') : 'en';

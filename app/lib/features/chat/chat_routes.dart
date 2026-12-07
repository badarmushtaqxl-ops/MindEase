import 'package:go_router/go_router.dart';

import '../../core/routing/app_paths.dart';
import 'ui/chat_list_screen.dart';
import 'ui/chat_screen.dart';

/// M7 — AI chatbot (Rehan). The host adds `chatRoutes()` to its GoRouter;
/// other screens open it with [AppPaths.chat].
class ChatRoutes {
  const ChatRoutes._();

  /// "My chats" (opened from the chat screen; returns a ChatListResult).
  static const list = '${AppPaths.chat}/list';
}

List<RouteBase> chatRoutes() => [
  GoRoute(path: AppPaths.chat, builder: (_, _) => const ChatScreen()),
  GoRoute(path: ChatRoutes.list, builder: (_, _) => const ChatListScreen()),
];

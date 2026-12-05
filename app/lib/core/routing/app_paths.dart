/// Route paths that one feature uses to open ANOTHER feature, without
/// importing it (features may depend only on lib/core).
class AppPaths {
  const AppPaths._();

  /// M2 diary for today.
  static const diary = '/diary';

  /// Diary, then go to [next] (an in-app path) on Continue / Skip.
  static String diaryThen(String next) =>
      '$diary?next=${Uri.encodeComponent(next)}';

  /// M7 AI chatbot.
  static const chat = '/chat';

  /// M9 counselor list (Umayya). Until M9 is merged the host shows a placeholder.
  static const counselors = '/counselors';

  /// M11 community feed (hidden unless AppConfig.featureCommunity).
  static const community = '/community';
}

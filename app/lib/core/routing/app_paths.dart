/// Route paths that one feature uses to open ANOTHER feature, without
/// importing it (features may depend only on lib/core).
class AppPaths {
  const AppPaths._();

  static String _then(String path, String? next) =>
      next == null ? path : '$path?next=${Uri.encodeComponent(next)}';

  // ── Onboarding + login ──────────────────────────────────────────────
  static const intro = '/intro';
  static const login = '/login';
  static const signUp = '/login/sign-up';
  static const counselorSignUp = '/login/counselor-sign-up';
  static const resetPassword = '/login/reset';

  /// After the reset email's link opened the app.
  static const newPassword = '/login/new-password';

  /// After sign-up when the email must be confirmed first ("Check your inbox").
  static const checkEmail = '/login/check-email';
  static String checkEmailFor(String email) =>
      '$checkEmail?email=${Uri.encodeComponent(email)}';

  /// An email link opened the app but had expired / was already used.
  static const linkProblem = '/login/link-problem';

  // ── Student bottom tabs (home shell) ────────────────────────────────
  static const home = '/home';
  static const habits = '/habits';
  static const library = '/library';
  static const care = '/care';
  static const profile = '/profile';

  /// Counselor portal (M9): Home tab; the other tabs are under it.
  static const counselorHome = '/counselor';

  // ── Daily check-in flow ─────────────────────────────────────────────
  /// M1 questions start screen.
  static const checkin = '/checkin';

  /// M1 "My past check-ins".
  static const checkinHistory = '/checkin/history';

  /// M2 diary for today.
  static const diary = '/diary';

  /// Diary, then go to [next] (an in-app path) on Continue / Skip.
  static String diaryThen(String next) => _then(diary, next);

  /// M3 habit form for today; then [next] on Save / Skip.
  static const habitsLog = '/habit-log';
  static String habitsLogThen(String? next) => _then(habitsLog, next);

  /// Combined result (Q + D + H → level by the backend) with "Why this result?".
  static String result(String assessmentId) => '/result/$assessmentId';

  /// A saved result, opened later (home card, trends): shown exactly as saved.
  static String savedResult(String resultId) => '/results/$resultId';

  /// The whole daily flow after the questions: diary → habits → result.
  static String afterQuestions(String assessmentId) =>
      diaryThen(habitsLogThen(result(assessmentId)));

  // ── Support ─────────────────────────────────────────────────────────
  /// M6 content item.
  static String content(String id) => '/content/$id';

  /// M6 4-7-8 breathing exercise.
  static const breathing = '/breathing';

  /// M7 AI chatbot.
  static const chat = '/chat';

  /// M9 "Talk to a counselor": the booking form lists the counselors.
  static const counselors = '/book';

  /// M9 booking form; [counselorId] preselects a counselor.
  static String book({String? counselorId}) => counselorId == null
      ? '/book'
      : '/book?counselor=${Uri.encodeComponent(counselorId)}';

  /// M11 community feed (hidden unless AppConfig.featureCommunity).
  static const community = '/community';
}

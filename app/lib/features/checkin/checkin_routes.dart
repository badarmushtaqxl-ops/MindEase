import 'package:go_router/go_router.dart';

import 'ui/checkin_start_screen.dart';
import 'ui/history_screen.dart';
import 'ui/question_screen.dart';
import 'ui/result_placeholder_screen.dart';
import 'ui/review_screen.dart';

/// M1 — the check-in questions (Rehan). The host app adds
/// `checkinRoutes(homePath: …)` to its GoRouter; other code navigates with
/// the path constants only.
class CheckinRoutes {
  const CheckinRoutes._();

  static const start = '/checkin';
  static const questions = '/checkin/questions';
  static const review = '/checkin/review';
  static const history = '/checkin/history';
  static String result(String assessmentId) => '/checkin/result/$assessmentId';
}

/// [homePath]: where "Done" on the result screen goes (the host's home).
List<RouteBase> checkinRoutes({required String homePath}) => [
  GoRoute(
    path: CheckinRoutes.start,
    builder: (_, _) => const CheckinStartScreen(),
  ),
  GoRoute(
    path: CheckinRoutes.questions,
    builder: (_, _) => const QuestionScreen(),
  ),
  GoRoute(path: CheckinRoutes.review, builder: (_, _) => const ReviewScreen()),
  GoRoute(
    path: CheckinRoutes.history,
    builder: (_, _) => const HistoryScreen(),
  ),
  GoRoute(
    path: '/checkin/result/:id',
    builder: (_, state) => ResultPlaceholderScreen(
      assessmentId: state.pathParameters['id']!,
      homePath: homePath,
    ),
  ),
];

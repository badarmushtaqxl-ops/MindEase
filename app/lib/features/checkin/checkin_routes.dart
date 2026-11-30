import 'package:go_router/go_router.dart';

import 'ui/checkin_start_screen.dart';

/// M1 — the check-in questions (Rehan). The host app adds [checkinRoutes] to
/// its GoRouter; other code navigates with the path constants only.
class CheckinRoutes {
  const CheckinRoutes._();

  static const start = '/checkin';
}

final checkinRoutes = <RouteBase>[
  GoRoute(
    path: CheckinRoutes.start,
    builder: (_, _) => const CheckinStartScreen(),
  ),
];

import 'package:go_router/go_router.dart';

import 'ui/book_screen.dart';

/// The booking form (full screen). The Care TAB itself is [CareTab].
List<RouteBase> appointmentsRoutes() => [
  GoRoute(
    path: '/book',
    builder: (_, state) =>
        BookScreen(counselorId: state.uri.queryParameters['counselor']),
  ),
];

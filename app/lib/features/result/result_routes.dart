import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'ui/result_screen.dart';

/// [suggestions]: builds the M6 "Suggested for you" list (given by the host).
List<RouteBase> resultRoutes({Widget Function()? suggestions}) => [
  GoRoute(
    path: '/result/:assessmentId',
    builder: (_, state) => ResultScreen(
      assessmentId: state.pathParameters['assessmentId'],
      suggestions: suggestions?.call(),
    ),
  ),
  GoRoute(
    path: '/results/:resultId',
    builder: (_, state) => ResultScreen(
      resultId: state.pathParameters['resultId'],
      suggestions: suggestions?.call(),
    ),
  ),
];

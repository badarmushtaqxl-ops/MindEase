import 'package:go_router/go_router.dart';

import '../../core/routing/app_paths.dart';
import 'ui/intro_screen.dart';

List<RouteBase> onboardingRoutes() => [
  GoRoute(path: AppPaths.intro, builder: (_, _) => const IntroScreen()),
];

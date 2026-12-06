import 'package:go_router/go_router.dart';

import '../../core/routing/app_paths.dart';
import 'ui/login_screen.dart';
import 'ui/reset_password_screen.dart';
import 'ui/sign_up_screen.dart';

/// Login, student sign-up and password reset (Supabase Auth only).
List<RouteBase> authRoutes() => [
  GoRoute(
    path: AppPaths.login,
    builder: (_, _) => const LoginScreen(),
    routes: [
      GoRoute(path: 'sign-up', builder: (_, _) => const SignUpScreen()),
      GoRoute(path: 'reset', builder: (_, _) => const ResetPasswordScreen()),
    ],
  ),
];

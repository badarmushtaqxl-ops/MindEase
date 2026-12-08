import 'package:go_router/go_router.dart';

import '../../core/routing/app_paths.dart';
import 'ui/check_email_screen.dart';
import 'ui/counselor_sign_up_screen.dart';
import 'ui/link_problem_screen.dart';
import 'ui/login_screen.dart';
import 'ui/new_password_screen.dart';
import 'ui/reset_password_screen.dart';
import 'ui/sign_up_screen.dart';

/// Login, student and counselor sign-up, password reset.
List<RouteBase> authRoutes() => [
  GoRoute(
    path: AppPaths.login,
    builder: (_, _) => const LoginScreen(),
    routes: [
      GoRoute(path: 'sign-up', builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: 'counselor-sign-up',
        builder: (_, _) => const CounselorSignUpScreen(),
      ),
      GoRoute(path: 'reset', builder: (_, _) => const ResetPasswordScreen()),
      GoRoute(
        path: 'new-password',
        builder: (_, _) => const NewPasswordScreen(),
      ),
      GoRoute(
        path: 'check-email',
        builder: (_, state) =>
            CheckEmailScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(
        path: 'link-problem',
        builder: (_, _) => const LinkProblemScreen(),
      ),
    ],
  ),
];

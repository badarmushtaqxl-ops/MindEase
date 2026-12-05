import 'dart:async';

import 'package:go_router/go_router.dart';

import 'package:flutter/material.dart';

import '../core/auth/auth_service.dart';
import '../core/config/app_config.dart';
import '../core/l10n/app_localizations.dart';
import '../core/routing/app_paths.dart';
import '../features/chat/chat_routes.dart';
import '../features/checkin/checkin_routes.dart';
import '../features/community/community_routes.dart';
import '../features/diary/diary_routes.dart';
import 'home_screen.dart';
import 'login_screen.dart';

/// TEMPORARY host routing. Umayya's app has the real router; when merging,
/// add each feature's route list (e.g. [checkinRoutes]) to hers.
/// [auth] is null in DEV fake-login mode: no login screen, no redirect.
GoRouter buildHostRouter(AuthService? auth) {
  return GoRouter(
    initialLocation: '/home',
    refreshListenable: auth == null ? null : _StreamListenable(auth.changes),
    redirect: (context, state) {
      if (auth == null) return null;
      final atLogin = state.matchedLocation == '/login';
      if (!auth.isLoggedIn) return atLogin ? null : '/login';
      if (atLogin) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
      ...checkinRoutes(homePath: '/home'),
      ...diaryRoutes(homePath: '/home'),
      ...chatRoutes(),
      if (AppConfig.featureCommunity) ...communityRoutes(),
      // Placeholder until Umayya's M9 counselor list is merged.
      GoRoute(
        path: AppPaths.counselors,
        builder: (context, _) => Scaffold(
          appBar: AppBar(),
          body: Center(
            child: Text(AppLocalizations.of(context).chatCounselorSoon),
          ),
        ),
      ),
    ],
  );
}

class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

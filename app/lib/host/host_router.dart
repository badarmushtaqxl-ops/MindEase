import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/auth_service.dart';
import '../features/checkin/checkin_routes.dart';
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

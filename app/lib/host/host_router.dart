import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/me.dart';
import '../core/config/app_config.dart';
import '../core/routing/app_paths.dart';
import '../features/appointments/appointments.dart';
import '../features/auth/auth.dart';
import '../features/chat/chat_routes.dart';
import '../features/checkin/checkin_routes.dart';
import '../features/community/community_routes.dart';
import '../features/content/content.dart';
import '../features/counselor/counselor.dart';
import '../features/diary/diary_routes.dart';
import '../features/habits/habits.dart';
import '../features/home/home.dart';
import '../features/onboarding/onboarding.dart';
import '../features/profile/profile.dart';
import '../features/result/result.dart';
import '../features/trends/trends.dart';

/// What the router needs to know to send the user to the right place.
class RouterGate {
  const RouterGate({
    required this.isLoggedIn,
    required this.introSeen,
    required this.me,
    this.inPasswordRecovery = _never,
    this.linkProblem = _never,
  });

  static bool _never() => false;

  /// null in DEV fake-login mode: no login screen, no redirect.
  final bool Function()? isLoggedIn;
  final bool Function() introSeen;

  /// The backend's view of the user, once loaded (null while loading).
  final Me? Function() me;

  /// The reset email's link opened the app: only "Set new password".
  final bool Function() inPasswordRecovery;

  /// An email link opened the app but did not work (expired / used).
  final bool Function() linkProblem;
}

const _openPaths = {AppPaths.intro, AppPaths.login};

/// The app's routes: every feature's route list in one GoRouter.
GoRouter buildHostRouter(
  RouterGate gate, {
  Listenable? refresh,
  String initialLocation = AppPaths.home,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refresh,
    redirect: (context, state) {
      final loggedIn = gate.isLoggedIn;
      final loc = state.matchedLocation;
      final open = _openPaths.any((p) => loc == p || loc.startsWith('$p/'));
      if (gate.linkProblem()) {
        return loc == AppPaths.linkProblem ? null : AppPaths.linkProblem;
      }
      if (gate.inPasswordRecovery()) {
        return loc == AppPaths.newPassword ? null : AppPaths.newPassword;
      }
      if (loc == AppPaths.newPassword) {
        return loggedIn == null || loggedIn() ? AppPaths.home : AppPaths.login;
      }
      if (loggedIn != null && !loggedIn()) {
        if (open) return null;
        return gate.introSeen() ? AppPaths.login : AppPaths.intro;
      }
      // Logged in (or DEV): the login screen moves on itself after its role check.
      if (loc == AppPaths.intro) return AppPaths.home;
      if (open) return null;
      final me = gate.me();
      final inCounselor = loc.startsWith(AppPaths.counselorHome);
      if (me != null && me.isCounselor && !inCounselor) {
        return AppPaths.counselorHome;
      }
      if (me != null && me.isStudent && inCounselor) return AppPaths.home;
      return null;
    },
    routes: [
      ...onboardingRoutes(),
      ...authRoutes(),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) =>
            CompleteProfileGate(child: StudentShell(shell: shell)),
        branches: [
          _tab(AppPaths.home, const HomeTab()),
          _tab(AppPaths.habits, const HabitsTab(trend: TrendChartCard())),
          _tab(AppPaths.library, const LibraryTab()),
          _tab(AppPaths.care, const CareTab()),
          _tab(AppPaths.profile, const ProfileTab(consents: ConsentList())),
        ],
      ),
      ...counselorRoutes(),
      ...habitsRoutes(),
      ...resultRoutes(suggestions: () => const SuggestedContent()),
      ...contentRoutes(),
      ...appointmentsRoutes(),
      ...checkinRoutes(homePath: AppPaths.home),
      ...diaryRoutes(homePath: AppPaths.home),
      ...chatRoutes(),
      if (AppConfig.featureCommunity) ...communityRoutes(),
    ],
  );
}

StatefulShellBranch _tab(String path, Widget page) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => page)],
);

/// Pings the router when login or the backend profile changes.
class RouterRefresh extends ChangeNotifier {
  RouterRefresh([Stream<dynamic>? stream]) {
    _sub = stream?.listen((_) => notifyListeners());
  }

  StreamSubscription<dynamic>? _sub;

  void ping() => notifyListeners();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

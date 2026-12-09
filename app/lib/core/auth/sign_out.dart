import 'dart:async';

import '../api/api_client.dart';
import 'auth_service.dart';

/// Signs out and tells the audit log first ("logout" / "logout everywhere",
/// migration 0021). The log call is short and may fail: it never blocks or
/// delays the sign-out itself.
Future<void> signOutLogged(
  ApiClient api,
  AuthService auth, {
  bool everywhere = false,
}) async {
  if (auth.isLoggedIn) {
    try {
      await api
          .post(
            '/api/v1/me/events',
            body: {'action': everywhere ? 'logout_everywhere' : 'logout'},
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      // Offline or server down: sign out anyway.
    }
  }
  if (everywhere) {
    await auth.signOutEverywhere();
  } else {
    await auth.signOut();
  }
}

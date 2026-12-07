import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/auth_service.dart';

/// [newPassword]: the reset email's link opened the portal; only the
/// "Set a new password" page until it is saved.
enum AdminGate { signedOut, checking, admin, newPassword }

/// Why the admin login was refused, in English (admin UI).
class AdminRefused implements Exception {
  const AdminRefused(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The admin portal's login state. Same login as the app (dev-auth now,
/// Supabase later), then the role from GET /api/v1/me: only an ADMIN gets
/// in; a student or counselor is signed out again at once. The backend
/// refuses them on every /admin route anyway (rule 11) — this is the door.
class AdminSession extends ChangeNotifier {
  AdminSession(this._auth, this._api) {
    _sub = _auth.changes.listen((_) {
      if (_auth.inPasswordRecovery) {
        if (_gate != AdminGate.newPassword) _set(AdminGate.newPassword);
        return;
      }
      // Logged out somewhere else (e.g. a refused token refresh).
      if (!_auth.isLoggedIn && _gate != AdminGate.signedOut) {
        _set(AdminGate.signedOut);
      }
    });
    if (_auth.inPasswordRecovery) {
      _gate = AdminGate.newPassword;
    } else if (_auth.isLoggedIn) {
      _gate = AdminGate.checking;
    }
  }

  final AuthService _auth;
  final ApiClient _api;
  late final StreamSubscription<void> _sub;

  AdminGate _gate = AdminGate.signedOut;
  AdminGate get gate => _gate;
  bool get isAdmin => _gate == AdminGate.admin;
  String? get email => _auth.email;

  /// A message for the login screen after a refused or ended session.
  String? notice;

  void _set(AdminGate g) {
    _gate = g;
    notifyListeners();
  }

  /// At start: checks a saved session (it must still be an admin).
  Future<void> start() async {
    if (_auth.inPasswordRecovery) return _set(AdminGate.newPassword);
    if (!_auth.isLoggedIn) return _set(AdminGate.signedOut);
    try {
      await _checkRole();
    } on AdminRefused catch (e) {
      notice = e.message;
    } on ApiException catch (e) {
      notice = e.message;
      await _auth.signOut();
      _set(AdminGate.signedOut);
    }
  }

  Future<void> signIn(String email, String password) async {
    notice = null;
    await _auth.signIn(email: email, password: password);
    try {
      await _checkRole();
    } on ApiException catch (e) {
      await _auth.signOut();
      _set(AdminGate.signedOut);
      throw AdminRefused(
        e.code == 'account_suspended'
            ? 'This account is suspended.'
            : e.message,
      );
    }
  }

  /// Sends the reset email (the same answer whether or not the email has an
  /// account). Its link opens this portal again.
  Future<void> sendReset(String email) => _auth.resetPassword(email);

  /// After the reset link: save the new password, then the usual admin check
  /// (a student or counselor is signed out again).
  Future<void> saveNewPassword(String password) async {
    await _auth.setNewPassword(password);
    _set(AdminGate.checking);
    try {
      await _checkRole();
    } on ApiException catch (e) {
      await _auth.signOut();
      _set(AdminGate.signedOut);
      throw AdminRefused(e.message);
    }
  }

  Future<void> _checkRole() async {
    final me = Map<String, dynamic>.from(await _api.get('/api/v1/me') as Map);
    if (me['role'] != 'admin') {
      await _auth.signOut();
      _set(AdminGate.signedOut);
      throw const AdminRefused(
        'This portal is for admins only. Students and counsellors use the '
        'MindEase app.',
      );
    }
    _set(AdminGate.admin);
  }

  Future<void> signOut() async {
    notice = null;
    await _auth.signOut();
    _set(AdminGate.signedOut);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

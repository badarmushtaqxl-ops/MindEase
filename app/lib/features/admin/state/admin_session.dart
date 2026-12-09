import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/auth/sign_out.dart';

/// [newPassword]: the reset email's link opened the portal; only the
/// "Set a new password" page until it is saved.
/// [emailConfirmed]: a student's / counselor's "Confirm your email" link
/// opened the portal (localhost:5555): "Email confirmed, now sign in on the
/// app" — they are not let in here.
/// [linkProblem]: an email link opened the portal but expired / was used.
enum AdminGate {
  signedOut,
  checking,
  admin,
  newPassword,
  emailConfirmed,
  linkProblem,
}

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
  AdminSession(this._auth, this._api, {this.openedByEmailLink = false}) {
    _sub = _auth.changes.listen((_) {
      if (_auth.linkProblem != null) {
        if (_gate != AdminGate.linkProblem) _set(AdminGate.linkProblem);
        return;
      }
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

  /// The page was opened from an email link (a `code` / token in the URL,
  /// read in main_admin.dart before Supabase clears it).
  final bool openedByEmailLink;
  late final StreamSubscription<void> _sub;

  AdminGate _gate = AdminGate.signedOut;
  AdminGate get gate => _gate;
  bool get isAdmin => _gate == AdminGate.admin;
  String? get email => _auth.email;

  /// The admin's own account id (the Users page never offers to disable it).
  String? myId;

  /// A message for the login screen after a refused or ended session.
  String? notice;

  void _set(AdminGate g) {
    _gate = g;
    notifyListeners();
  }

  /// At start: checks a saved session (it must still be an admin).
  Future<void> start() async {
    if (_auth.linkProblem != null) return _set(AdminGate.linkProblem);
    if (_auth.inPasswordRecovery) return _set(AdminGate.newPassword);
    if (!_auth.isLoggedIn) return _set(AdminGate.signedOut);
    try {
      await _checkRole(fromLink: openedByEmailLink);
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

  /// After the reset link: save the new password, end that session and go
  /// back to sign in with the new password.
  Future<void> saveNewPassword(String password) async {
    await _auth.setNewPassword(password);
    await _auth.signOut();
    notice = null;
    saved = true;
    _set(AdminGate.signedOut);
  }

  /// The new password was just saved (the login page says so once).
  bool saved = false;

  /// The link-problem / email-confirmed page is done: to the login page.
  void toLogin() {
    _auth.clearLinkProblem();
    _set(AdminGate.signedOut);
  }

  Future<void> _checkRole({bool fromLink = false}) async {
    final me = Map<String, dynamic>.from(await _api.get('/api/v1/me') as Map);
    if (me['role'] != 'admin' && fromLink) {
      // A student / counselor confirmed the email: the link landed here.
      await _auth.signOut();
      _set(AdminGate.emailConfirmed);
      return;
    }
    if (me['role'] != 'admin') {
      await _auth.signOut();
      _set(AdminGate.signedOut);
      throw const AdminRefused(
        'This portal is for admins only. Students and counsellors use the '
        'MindEase app.',
      );
    }
    myId = '${me['id']}';
    _set(AdminGate.admin);
  }

  /// Profile menu "Sign out" (logged in the audit log first).
  Future<void> signOut() async {
    notice = null;
    await signOutLogged(_api, _auth);
    _set(AdminGate.signedOut);
  }

  /// Profile menu "Sign out everywhere": every device, at once.
  Future<void> signOutEverywhere() async {
    notice = 'You were signed out on every device.';
    await signOutLogged(_api, _auth, everywhere: true);
    _set(AdminGate.signedOut);
  }

  /// Profile menu "Change password" (checks the current one first).
  Future<void> changePassword(String current, String next) =>
      _auth.changePassword(current: current, next: next);

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

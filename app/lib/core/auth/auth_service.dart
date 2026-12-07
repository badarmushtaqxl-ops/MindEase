import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import '../validation/credentials.dart';

/// What the API client needs from login: a token, a refresh, a log out.
abstract class TokenSource {
  String? get accessToken;
  Future<bool> refresh();
  Future<void> signOut();
}

/// Why a login action failed, in words the screens can translate.
enum AuthFailure {
  /// Email or password not right (Supabase does not say which).
  invalidCredentials,
  wrongPassword,
  unknownEmail,
  emailNotConfirmed,
  weakPassword,

  /// Not a proper name@domain.tld address.
  invalidEmail,
  emailTaken,
  invalidDetails,
  suspended,

  /// The login provider cannot do this (Supabase counselor sign-up).
  notAvailable,
  other,
}

class AuthError implements Exception {
  const AuthError(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthError($failure)';
}

/// THE login interface. Screens, the router and the API client only know
/// this, so the provider behind it can change without touching them:
///   - [DevAuthService] (now): our backend's dev-only /api/v1/dev-auth
///   - [SupabaseAuthService] (later): Supabase Auth (CLAUDE.md rule 9)
/// Both give a Supabase-shaped JWT, which the backend checks the same way.
abstract class AuthService implements TokenSource {
  bool get isLoggedIn;

  /// The logged-in email, if any (shown on the Profile tab).
  String? get email;

  /// Fires on log in and log out (the router listens).
  Stream<void> get changes;

  /// Load a saved session at app start (kept across restarts).
  Future<void> restore();

  Future<void> signIn({required String email, required String password});

  /// Student sign-up. Returns true when a session started at once; false when
  /// the student must confirm the email first (Supabase with confirmation on).
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String department,
  });

  /// Counselor sign-up. The account starts NOT verified: the portal shows
  /// "waiting for approval" until the admin checks it (rule 11). Returns
  /// true when a session started at once.
  Future<bool> signUpCounselor({
    required String email,
    required String password,
    required String fullName,
    required String title,
    required int feePkr,
  });

  Future<void> resetPassword(String email);

  /// DEV ONLY: "Continue as test student" (the dev student from dev_db.ps1).
  bool get canUseTestStudent;
  Future<void> continueAsTestStudent();
}

/// Supabase Auth, for when the project is connected. Supabase keeps its own
/// session on the phone; [restore] has nothing to do.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._auth);

  final supa.GoTrueClient _auth;

  @override
  Stream<void> get changes => _auth.onAuthStateChange.where(
    (c) => c.event != supa.AuthChangeEvent.tokenRefreshed,
  );

  supa.Session? get _session => _auth.currentSession;

  @override
  bool get isLoggedIn => _session != null;

  @override
  String? get email => _session?.user.email;

  @override
  String? get accessToken => _session?.accessToken;

  @override
  Future<void> restore() async {}

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _auth.signInWithPassword(
          email: normalizeEmail(email),
          password: password,
        ),
      );

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String department,
  }) async {
    final res = await _guard(
      () => _auth.signUp(
        email: normalizeEmail(email),
        password: password,
        // Profile details only; the role is never taken from the phone.
        data: {'full_name': fullName.trim(), 'department': department.trim()},
      ),
    );
    return res.session != null;
  }

  /// Not with Supabase yet: the phone may never set its own role, so a
  /// counselor account needs a backend step (or the admin) that does not
  /// exist yet. Only the dev login can do it for now.
  @override
  Future<bool> signUpCounselor({
    required String email,
    required String password,
    required String fullName,
    required String title,
    required int feePkr,
  }) async => throw const AuthError(AuthFailure.notAvailable);

  @override
  Future<void> resetPassword(String email) =>
      _guard(() => _auth.resetPasswordForEmail(normalizeEmail(email)));

  @override
  bool get canUseTestStudent => false;

  @override
  Future<void> continueAsTestStudent() async {}

  @override
  Future<bool> refresh() async {
    try {
      final res = await _auth.refreshSession();
      return res.session != null;
    } on supa.AuthException {
      return false;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on supa.AuthException catch (e) {
      throw AuthError(switch (e.code) {
        'invalid_credentials' => AuthFailure.invalidCredentials,
        'email_not_confirmed' => AuthFailure.emailNotConfirmed,
        'weak_password' => AuthFailure.weakPassword,
        'user_already_exists' || 'email_exists' => AuthFailure.emailTaken,
        _ => AuthFailure.other,
      });
    }
  }
}

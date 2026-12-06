import 'package:supabase_flutter/supabase_flutter.dart';

/// What the API client needs from login: a token, a refresh, a log out.
/// (An interface so the API client can be tested without Supabase.)
abstract class TokenSource {
  String? get accessToken;
  Future<bool> refresh();
  Future<void> signOut();
}

/// Why a login action failed, in words the screens can translate.
enum AuthFailure {
  wrongPassword,
  emailNotConfirmed,
  weakPassword,
  emailTaken,
  other,
}

class AuthError implements Exception {
  const AuthError(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthError($failure)';
}

/// The login actions the screens use (log in, sign up, reset, log out).
/// An interface so the screens can be tested without Supabase.
abstract class AuthGateway {
  /// The logged-in email, if any (shown on the Profile tab).
  String? get email;
  Future<void> signIn({required String email, required String password});

  /// Student sign-up. Returns true when a session started at once (email
  /// confirmation off); false when the student must confirm the email first.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  });
  Future<void> resetPassword(String email);
  Future<void> signOut();
}

/// Supabase is used ONLY for login (CLAUDE.md rule 9). All data goes through
/// the FastAPI backend with the access token from here.
class AuthService implements TokenSource, AuthGateway {
  AuthService(this._auth);

  final GoTrueClient _auth;

  Stream<AuthState> get changes => _auth.onAuthStateChange;

  Session? get session => _auth.currentSession;

  bool get isLoggedIn => session != null;

  @override
  String? get email => session?.user.email;

  @override
  String? get accessToken => session?.accessToken;

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _auth.signInWithPassword(email: email.trim(), password: password),
      );

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final res = await _guard(
      () => _auth.signUp(
        email: email.trim(),
        password: password,
        // Only the name; the role is never taken from what the phone sends.
        data: {'full_name': fullName.trim()},
      ),
    );
    return res.session != null;
  }

  @override
  Future<void> resetPassword(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email.trim()));

  @override
  Future<bool> refresh() async {
    try {
      final res = await _auth.refreshSession();
      return res.session != null;
    } on AuthException {
      return false;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AuthException catch (e) {
      throw AuthError(switch (e.code) {
        'invalid_credentials' => AuthFailure.wrongPassword,
        'email_not_confirmed' => AuthFailure.emailNotConfirmed,
        'weak_password' => AuthFailure.weakPassword,
        'user_already_exists' || 'email_exists' => AuthFailure.emailTaken,
        _ => AuthFailure.other,
      });
    }
  }
}

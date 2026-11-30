import 'package:supabase_flutter/supabase_flutter.dart';

/// What the API client needs from login: a token, a refresh, a log out.
/// (An interface so the API client can be tested without Supabase.)
abstract class TokenSource {
  String? get accessToken;
  Future<bool> refresh();
  Future<void> signOut();
}

/// Supabase is used ONLY for login (CLAUDE.md rule 9). All data goes through
/// the FastAPI backend with the access token from here.
class AuthService implements TokenSource {
  AuthService(this._auth);

  final GoTrueClient _auth;

  Stream<AuthState> get changes => _auth.onAuthStateChange;

  Session? get session => _auth.currentSession;

  bool get isLoggedIn => session != null;

  @override
  String? get accessToken => session?.accessToken;

  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithPassword(email: email.trim(), password: password);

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
}

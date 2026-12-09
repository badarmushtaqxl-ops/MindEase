import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import '../config/app_config.dart';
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

  /// The new password is the same as the old one (reset).
  samePassword,

  /// The login provider cannot do this (Supabase counselor sign-up).
  notAvailable,

  /// Too many emails in a short time (Supabase rate limit).
  rateLimited,
  other,
}

/// Why an email link (confirm sign-up, reset password) did not work.
enum AuthLinkProblem {
  /// Expired or already used (Supabase `otp_expired`, a used PKCE code).
  expired,

  /// Any other problem with the link.
  invalid,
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
  /// [age] and [department] (a code, e.g. "cs") follow credentials.dart; the
  /// server checks them again (sign-up trigger / dev-auth).
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required int age,
    required String department,
  });

  /// Sends the "Confirm your email" email again (after sign-up, or when a
  /// login says the email is not confirmed yet).
  Future<void> resendConfirmation(String email);

  /// Set when an email link opened the app but did not work (expired or used).
  /// The router then shows the "link problem" screen.
  AuthLinkProblem? get linkProblem;
  void clearLinkProblem();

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

  /// Sends the reset email. Its link opens the app (phone: [resetDeepLink],
  /// web: this page), which then shows "Set new password".
  Future<void> resetPassword(String email);

  /// True after the reset link opened the app: the user is logged in only to
  /// choose a new password, and the router shows only that screen.
  bool get inPasswordRecovery;

  /// Sets the new password and ends the recovery state (user stays logged in).
  Future<void> setNewPassword(String password);

  /// Profile / admin "Change password": checks [current] first, then saves
  /// [next] (same password rules as sign-up). Wrong current password →
  /// [AuthFailure.wrongPassword].
  Future<void> changePassword({required String current, required String next});

  /// "Sign out everywhere": ends the sessions on ALL devices (the backend
  /// refuses their tokens at once, migration 0021), then this one.
  Future<void> signOutEverywhere();

  /// DEV ONLY: "Continue as test student" (the dev student from dev_db.ps1).
  bool get canUseTestStudent;
  Future<void> continueAsTestStudent();
}

/// Where the phone's reset link lands (AndroidManifest intent filter; also in
/// Supabase → Authentication → URL Configuration → Redirect URLs).
const resetDeepLink = 'pk.edu.cuiwah.mindease://reset-password';

/// Where the phone's "Confirm your email" link lands (same two places).
const confirmDeepLink = 'pk.edu.cuiwah.mindease://confirm-email';

/// One stream with the events of all [streams] (no extra package needed).
Stream<void> mergeStreams(List<Stream<dynamic>> streams) {
  late final StreamController<void> out;
  final subs = <StreamSubscription<dynamic>>[];
  out = StreamController<void>.broadcast(
    onListen: () {
      for (final s in streams) {
        subs.add(s.listen((_) => out.add(null), onError: (Object _) {}));
      }
    },
    onCancel: () {
      for (final s in subs) {
        s.cancel();
      }
      subs.clear();
    },
  );
  return out.stream;
}

/// Supabase's error in a link → what the screen says.
AuthLinkProblem linkProblemOf(Object error) {
  if (error is supa.AuthException) {
    final codes = {error.statusCode, error.code};
    if (codes.contains('otp_expired') ||
        codes.contains('flow_state_not_found') ||
        codes.contains('flow_state_expired') ||
        codes.contains('bad_code_verifier') ||
        error.message.toLowerCase().contains('expired')) {
      return AuthLinkProblem.expired;
    }
  }
  return AuthLinkProblem.invalid;
}

/// Supabase Auth (AUTH_PROVIDER=supabase). Supabase keeps its own session on
/// the phone / in the browser; [restore] has nothing to do. The role is never
/// sent from here: the database's sign-up trigger makes a student, or an
/// UNVERIFIED counselor for the counselor form (migration 0018).
class SupabaseAuthService implements AuthService {
  SupabaseAuthService(
    this._auth, {
    Dio? http,
    String supabaseUrl = AppConfig.supabaseUrl,
    String publishableKey = AppConfig.supabasePublishableKey,
  }) : _http = http ?? Dio(),
       _url = supabaseUrl,
       _key = publishableKey {
    // The auth stream replays its latest event, so a reset link handled
    // during Supabase.initialize is still seen here.
    _sub = _auth.onAuthStateChange.listen(
      (c) {
        if (c.event == supa.AuthChangeEvent.passwordRecovery) _recovery = true;
        if (c.event == supa.AuthChangeEvent.signedOut) _recovery = false;
      },
      // A link that did not work (expired / used): supabase_flutter puts the
      // error on this stream (getSessionFromUrl → notifyException).
      onError: (Object e) {
        _linkProblem = linkProblemOf(e);
        _problems.add(null);
      },
    );
  }

  final _problems = StreamController<void>.broadcast();
  AuthLinkProblem? _linkProblem;

  @override
  AuthLinkProblem? get linkProblem => _linkProblem;

  @override
  void clearLinkProblem() => _linkProblem = null;

  @override
  Future<void> resendConfirmation(String email) => _guard(
    () => _auth.resend(
      type: supa.OtpType.signup,
      email: normalizeEmail(email),
      emailRedirectTo: kIsWeb ? '${Uri.base.origin}/' : confirmDeepLink,
    ),
  );

  final supa.GoTrueClient _auth;
  final Dio _http;
  final String _url;
  final String _key;
  // Lives as long as the app.
  // ignore: unused_field
  late final StreamSubscription<supa.AuthState> _sub;
  bool _recovery = false;

  @override
  Stream<void> get changes => mergeStreams([
    _auth.onAuthStateChange
        .where((c) => c.event != supa.AuthChangeEvent.tokenRefreshed)
        .handleError((Object _) {}),
    _problems.stream,
  ]);

  @override
  bool get inPasswordRecovery => _recovery && isLoggedIn;

  @override
  Future<void> setNewPassword(String password) async {
    await _guard(
      () => _auth.updateUser(supa.UserAttributes(password: password)),
    );
    _recovery = false;
  }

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
    required int age,
    required String department,
  }) async {
    final res = await _guard(
      () => _auth.signUp(
        email: normalizeEmail(email),
        password: password,
        emailRedirectTo: kIsWeb ? '${Uri.base.origin}/' : confirmDeepLink,
        // Profile details only; the role is never taken from the phone. The
        // sign-up trigger checks them again and refuses bad ones (0019).
        data: {
          'account_type': 'student',
          'full_name': normalizeName(fullName),
          'age': age,
          'department': department,
        },
      ),
    );
    return res.session != null;
  }

  /// The account starts as an UNVERIFIED counselor (the sign-up trigger);
  /// nothing the phone sends can make it verified or an admin.
  @override
  Future<bool> signUpCounselor({
    required String email,
    required String password,
    required String fullName,
    required String title,
    required int feePkr,
  }) async {
    final res = await _guard(
      () => _auth.signUp(
        email: normalizeEmail(email),
        password: password,
        emailRedirectTo: kIsWeb ? '${Uri.base.origin}/' : confirmDeepLink,
        data: {
          'account_type': 'counselor',
          'full_name': normalizeName(fullName),
          'title': title.trim(),
          'fee_pkr': '$feePkr',
        },
      ),
    );
    return res.session != null;
  }

  @override
  Future<void> resetPassword(String email) => _guard(
    () => _auth.resetPasswordForEmail(
      normalizeEmail(email),
      // Web (admin): back to this page; phone: the app's deep link.
      redirectTo: kIsWeb ? '${Uri.base.origin}/' : resetDeepLink,
    ),
  );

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

  @override
  Future<void> signOutEverywhere() =>
      _auth.signOut(scope: supa.SignOutScope.global);

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    final mail = email;
    if (mail == null) throw const AuthError(AuthFailure.other);
    await checkPassword(mail, current);
    await _guard(() => _auth.updateUser(supa.UserAttributes(password: next)));
  }

  /// Is [password] right? Asks Supabase for a token WITHOUT touching this
  /// app's session, then ends that extra session at once.
  Future<void> checkPassword(String mail, String password) async {
    final base = _url.endsWith('/') ? _url.substring(0, _url.length - 1) : _url;
    final Response<dynamic> res;
    try {
      res = await _http.post<dynamic>(
        '$base/auth/v1/token',
        queryParameters: const {'grant_type': 'password'},
        data: {'email': mail, 'password': password},
        options: Options(headers: {'apikey': _key}),
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      throw AuthError(switch (code) {
        400 || 401 => AuthFailure.wrongPassword,
        429 => AuthFailure.rateLimited,
        _ => AuthFailure.other,
      });
    }
    final token = res.data is Map ? (res.data as Map)['access_token'] : null;
    if (token is String) {
      try {
        await _http.post<dynamic>(
          '$base/auth/v1/logout',
          queryParameters: const {'scope': 'local'},
          options: Options(
            headers: {'apikey': _key, 'Authorization': 'Bearer $token'},
          ),
        );
      } on DioException {
        // The extra session simply expires; the check itself worked.
      }
    }
  }

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on supa.AuthException catch (e) {
      throw AuthError(switch (e.code) {
        'invalid_credentials' => AuthFailure.invalidCredentials,
        'email_not_confirmed' => AuthFailure.emailNotConfirmed,
        'weak_password' => AuthFailure.weakPassword,
        'email_address_invalid' ||
        'validation_failed' => AuthFailure.invalidEmail,
        'user_banned' => AuthFailure.suspended,
        'same_password' => AuthFailure.samePassword,
        'user_already_exists' || 'email_exists' => AuthFailure.emailTaken,
        'over_email_send_rate_limit' ||
        'over_request_rate_limit' => AuthFailure.rateLimited,
        // The sign-up trigger refused the details (bad name / age /
        // department): Supabase says only "Database error saving new user".
        'unexpected_failure' => AuthFailure.invalidDetails,
        _ =>
          e.statusCode == '429'
              ? AuthFailure.rateLimited
              : e.message.contains('Database error saving new user')
              ? AuthFailure.invalidDetails
              : AuthFailure.other,
      });
    }
  }
}

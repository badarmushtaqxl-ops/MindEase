import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'auth_service.dart';
import '../validation/credentials.dart';
import 'session_store.dart';

/// DEV ONLY login provider, until Supabase is connected: our backend's
/// /api/v1/dev-auth routes (they exist only when the backend runs with
/// APP_ENV=dev and the local dev database). The backend signs a token in the
/// same shape as Supabase, so every other route works unchanged.
class DevAuthService implements AuthService {
  DevAuthService({
    required this._dio,
    required this._store,
    this.testStudentAllowed = false,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final Dio _dio;
  final SessionStore _store;
  final DateTime Function() _now;

  /// Shows "Continue as test student" (dev builds only).
  final bool testStudentAllowed;

  final _changes = StreamController<void>.broadcast();
  String? _token;
  String? _email;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  bool get isLoggedIn => _token != null;

  @override
  String? get email => _email;

  @override
  String? get accessToken => _token;

  @override
  bool get canUseTestStudent => testStudentAllowed;

  @override
  Future<void> restore() async {
    try {
      final saved = await _store.read();
      if (saved == null) return;
      final data = Map<String, dynamic>.from(jsonDecode(saved) as Map);
      final token = data['token'] as String?;
      if (token == null || _expired(token)) {
        await _store.delete();
        return;
      }
      _token = token;
      _email = data['email'] as String?;
    } catch (_) {
      // A broken saved session: start logged out.
      await _store.delete();
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _start('/api/v1/dev-auth/login', {
        'email': normalizeEmail(email),
        'password': password,
      });

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required int age,
    required String department,
  }) async {
    await _start('/api/v1/dev-auth/signup', {
      'full_name': normalizeName(fullName),
      'email': normalizeEmail(email),
      'age': age,
      'department': department,
      'password': password,
      'consent': true, // the screen only calls this after the box is ticked
    });
    return true;
  }

  @override
  Future<bool> signUpCounselor({
    required String email,
    required String password,
    required String fullName,
    required String title,
    required int feePkr,
  }) async {
    await _start('/api/v1/dev-auth/signup-counselor', {
      'full_name': normalizeName(fullName),
      'email': normalizeEmail(email),
      'title': title.trim(),
      'fee_pkr': feePkr,
      'password': password,
      'consent': true, // the screen only calls this after the box is ticked
    });
    return true;
  }

  @override
  Future<void> continueAsTestStudent() =>
      _start('/api/v1/dev-auth/test-student', const {});

  /// There is no reset email in dev; the screen still says "a link is on its way"
  /// (it never tells whether an account exists).
  @override
  Future<void> resetPassword(String email) async {}

  /// Dev accounts need no email confirmation (a session starts at once).
  @override
  Future<void> resendConfirmation(String email) async {}

  /// No email links in dev.
  @override
  AuthLinkProblem? get linkProblem => null;

  @override
  void clearLinkProblem() {}

  /// No reset link in dev, so never in the recovery state.
  @override
  bool get inPasswordRecovery => false;

  @override
  Future<void> setNewPassword(String password) async =>
      throw const AuthError(AuthFailure.notAvailable);

  /// Dev tokens last 30 days; there is nothing to refresh.
  @override
  Future<bool> refresh() async => false;

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/api/v1/dev-auth/change-password',
        data: {
          'email': _email ?? '',
          'current_password': current,
          'new_password': next,
        },
      );
    } on DioException catch (e) {
      throw AuthError(_failure(e));
    }
  }

  /// Dev tokens are not kept in a session list: this device only.
  @override
  Future<void> signOutEverywhere() => signOut();

  @override
  Future<void> signOut() async {
    final was = _token != null;
    _token = null;
    _email = null;
    await _store.delete();
    if (was) _changes.add(null);
  }

  Future<void> _start(String path, Map<String, dynamic> body) async {
    final Response<dynamic> res;
    try {
      res = await _dio.post<dynamic>(path, data: body);
    } on DioException catch (e) {
      throw AuthError(_failure(e));
    }
    final data = Map<String, dynamic>.from(res.data as Map);
    final user = Map<String, dynamic>.from(data['user'] as Map);
    _token = data['access_token'] as String;
    final mail = '${user['email'] ?? ''}';
    _email = mail.isEmpty ? null : mail;
    await _store.write(jsonEncode({'token': _token, 'email': _email}));
    _changes.add(null);
  }

  static AuthFailure _failure(DioException e) {
    final data = e.response?.data;
    final code = data is Map && data['error'] is Map
        ? '${(data['error'] as Map)['code']}'
        : '';
    return switch (code) {
      'wrong_password' => AuthFailure.wrongPassword,
      'same_password' => AuthFailure.samePassword,
      'unknown_email' => AuthFailure.unknownEmail,
      'email_taken' => AuthFailure.emailTaken,
      'weak_password' => AuthFailure.weakPassword,
      'invalid_email' => AuthFailure.invalidEmail,
      'account_suspended' => AuthFailure.suspended,
      'validation_error' ||
      'consent_required' ||
      'invalid_name' ||
      'age_out_of_range' ||
      'unknown_department' => AuthFailure.invalidDetails,
      _ => AuthFailure.other,
    };
  }

  /// Reads `exp` from the token (no signature check: the backend does that).
  bool _expired(String token) {
    try {
      final parts = token.split('.');
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final exp = (jsonDecode(payload) as Map)['exp'] as num;
      final expiry = DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000);
      return !_now().isBefore(expiry);
    } catch (_) {
      return true;
    }
  }
}

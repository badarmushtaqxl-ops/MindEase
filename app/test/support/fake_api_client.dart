import 'dart:async';

import 'package:dio/dio.dart' show FormData;
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/auth/auth_service.dart';

/// An ApiClient that answers from a table: 'GET /api/v1/me' → JSON (or a
/// function of the body, or an ApiException to throw). Records every call.
class RoutedApiClient extends ApiClient {
  RoutedApiClient([Map<String, Object?>? routes])
    : routes = {
        'GET /api/v1/me': {
          'id': 'u-1',
          'role': 'student',
          'preferred_language': 'en',
        },
        // A complete profile: no "Complete your profile" sheet by default.
        'GET /api/v1/me/profile': {
          'full_name': 'Test Student',
          'email': 'student@example.com',
          'age': 21,
          'department': 'cs',
          'complete': true,
        },
        // The audit log's "logout" event (answered with nothing).
        'POST /api/v1/me/events': null,
        ...?routes,
      },
      super(baseUrl: 'http://test', tokens: const FixedToken('t'));

  final Map<String, Object?> routes;
  final calls = <String>[];
  final bodies = <String, Object?>{};

  Future<dynamic> _answer(String method, String path, [Object? body]) async {
    final key = '$method $path';
    calls.add(key);
    bodies[key] = body;
    if (!routes.containsKey(key)) {
      throw ApiException(code: 'not_found', message: 'no fake for $key');
    }
    final r = routes[key];
    if (r is ApiException) throw r;
    if (r is Object? Function(Object?)) return r(body);
    return r;
  }

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) => _answer(
    'GET',
    query == null || query.isEmpty
        ? path
        : '$path?${Uri(queryParameters: query.map((k, v) => MapEntry(k, '$v'))).query}',
  );

  @override
  Future<dynamic> post(String path, {Object? body}) =>
      _answer('POST', path, body);

  @override
  Future<dynamic> put(String path, {Object? body}) =>
      _answer('PUT', path, body);

  @override
  Future<dynamic> putForm(String path, FormData form) =>
      _answer('PUT', path, form);

  @override
  Future<List<int>> getBytes(String path) async =>
      (await _answer('GET', path) as List).cast<int>();

  @override
  Future<dynamic> patch(String path, {Object? body}) =>
      _answer('PATCH', path, body);

  @override
  Future<dynamic> delete(String path) => _answer('DELETE', path);
}

/// Login actions without Supabase.
class FakeAuthService implements AuthService {
  FakeAuthService({
    this.failWith,
    this.sessionOnSignUp = false,
    this.loggedIn = true,
    this.testStudent = false,
    this.recovery = false,
  });

  AuthFailure? failWith;

  /// Opened by a reset link: only "Set new password" is shown.
  bool recovery;
  bool sessionOnSignUp;
  bool loggedIn;
  bool testStudent;
  final actions = <String>[];
  final _changes = StreamController<void>.broadcast();

  void _maybeFail() {
    if (failWith != null) throw AuthError(failWith!);
  }

  void _set(bool v) {
    loggedIn = v;
    _changes.add(null);
  }

  @override
  bool get isLoggedIn => loggedIn;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  String? get accessToken => loggedIn ? 'fake-token' : null;

  @override
  String? get email => 'student@example.com';

  @override
  bool get canUseTestStudent => testStudent;

  @override
  bool get inPasswordRecovery => recovery && loggedIn;

  @override
  Future<void> setNewPassword(String password) async {
    actions.add('setNewPassword');
    _maybeFail();
    recovery = false;
    _changes.add(null);
  }

  @override
  Future<void> restore() async => actions.add('restore');

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    actions.add('changePassword');
    _maybeFail();
  }

  @override
  Future<void> signOutEverywhere() async {
    actions.add('signOutEverywhere');
    _set(false);
  }

  @override
  Future<bool> refresh() async => false;

  @override
  Future<void> signIn({required String email, required String password}) async {
    actions.add('signIn $email');
    _maybeFail();
    _set(true);
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required int age,
    required String department,
  }) async {
    actions.add('signUp $email $fullName $age $department');
    _maybeFail();
    if (sessionOnSignUp) _set(true);
    return sessionOnSignUp;
  }

  @override
  Future<bool> signUpCounselor({
    required String email,
    required String password,
    required String fullName,
    required String title,
    required int feePkr,
  }) async {
    actions.add('signUpCounselor $email $fullName $title $feePkr');
    _maybeFail();
    if (sessionOnSignUp) _set(true);
    return sessionOnSignUp;
  }

  @override
  Future<void> continueAsTestStudent() async {
    actions.add('testStudent');
    _maybeFail();
    _set(true);
  }

  /// Set by a test: an email link opened the app but did not work.
  AuthLinkProblem? problem;

  @override
  AuthLinkProblem? get linkProblem => problem;

  @override
  void clearLinkProblem() => problem = null;

  @override
  Future<void> resendConfirmation(String email) async {
    actions.add('resend $email');
    _maybeFail();
  }

  @override
  Future<void> resetPassword(String email) async {
    actions.add('reset $email');
    _maybeFail();
  }

  @override
  Future<void> signOut() async {
    actions.add('signOut');
    _set(false);
  }
}

/// A token that never changes (the fake API client does not check it).
class FixedToken implements TokenSource {
  const FixedToken(this.token);

  final String token;

  @override
  String? get accessToken => token;

  @override
  Future<bool> refresh() async => false;

  @override
  Future<void> signOut() async {}
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/auth/auth_service.dart';
import 'package:mindease/core/auth/dev_auth_service.dart';
import 'package:mindease/core/auth/session_store.dart';

/// Answers like the backend's /api/v1/dev-auth routes, without a network.
class FakeBackend implements HttpClientAdapter {
  final requests = <String>[];
  final bodies = <Map<String, dynamic>>[];
  final accounts = <String, String>{};

  static ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  static ResponseBody _error(int status, String code) => _json(status, {
    'error': {'code': code, 'message': code},
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add('${options.method} ${options.path}');
    final body = Map<String, dynamic>.from(options.data as Map);
    bodies.add(body);
    final email = '${body['email'] ?? ''}'.trim().toLowerCase();
    switch (options.path) {
      case '/api/v1/dev-auth/signup':
        if (accounts.containsKey(email)) return _error(409, 'email_taken');
        accounts[email] = '${body['password']}';
        return _json(201, _session(email));
      case '/api/v1/dev-auth/signup-counselor':
        if (accounts.containsKey(email)) return _error(409, 'email_taken');
        accounts[email] = '${body['password']}';
        return _json(201, _session(email));
      case '/api/v1/dev-auth/login':
        if (!accounts.containsKey(email)) return _error(401, 'unknown_email');
        if (accounts[email] != body['password']) {
          return _error(401, 'wrong_password');
        }
        return _json(200, _session(email));
      case '/api/v1/dev-auth/test-student':
        return _json(200, _session(''));
    }
    return _error(404, 'not_found');
  }

  @override
  void close({bool force = false}) {}
}

/// A token shaped like the backend's (the app only reads `exp`).
String token({required DateTime expires}) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.'
      '${part({'sub': 'u1', 'exp': expires.millisecondsSinceEpoch ~/ 1000})}.sig';
}

Map<String, dynamic> _session(String email) => {
  'access_token': token(expires: DateTime.now().add(const Duration(days: 30))),
  'token_type': 'bearer',
  'expires_in': 2592000,
  'user': {'id': 'u1', 'email': email, 'full_name': 'X', 'role': 'student'},
};

void main() {
  late FakeBackend backend;
  late MemorySessionStore store;

  DevAuthService service() => DevAuthService(
    dio: Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = backend,
    store: store,
  );

  setUp(() {
    backend = FakeBackend();
    store = MemorySessionStore();
  });

  test(
    'sign up: logged in, token saved, the login change is announced',
    () async {
      final auth = service();
      final changes = <void>[];
      auth.changes.listen(changes.add);
      final started = await auth.signUp(
        email: ' a@cuiwah.edu.pk ',
        password: 'Long-enough1',
        fullName: ' Ayesha   Khan ',
        age: 20,
        department: 'cs',
      );
      expect(started, isTrue);
      expect(auth.isLoggedIn, isTrue);
      expect(auth.accessToken, isNotNull);
      expect(auth.email, 'a@cuiwah.edu.pk');
      expect(backend.bodies.single, {
        'full_name': 'Ayesha Khan',
        'email': 'a@cuiwah.edu.pk',
        'age': 20,
        'department': 'cs',
        'password': 'Long-enough1',
        'consent': true,
      });
      expect(store.value, contains(auth.accessToken));
      await Future<void>.delayed(Duration.zero);
      expect(changes, hasLength(1));
    },
  );

  test(
    'counselor sign-up: logged in, title and fee sent, never a role',
    () async {
      final auth = service();
      final started = await auth.signUpCounselor(
        email: ' Sana@Example.com ',
        password: 'Long-enough1',
        fullName: ' Sana ',
        title: ' Psychologist ',
        feePkr: 1200,
      );
      expect(started, isTrue);
      expect(auth.isLoggedIn, isTrue);
      expect(backend.requests.single, 'POST /api/v1/dev-auth/signup-counselor');
      expect(backend.bodies.single, {
        'full_name': 'Sana',
        'email': 'sana@example.com',
        'title': 'Psychologist',
        'fee_pkr': 1200,
        'password': 'Long-enough1',
        'consent': true,
      });
    },
  );

  test('duplicate email → emailTaken, still logged out', () async {
    backend.accounts['a@cuiwah.edu.pk'] = 'x';
    final auth = service();
    await expectLater(
      auth.signUp(
        email: 'a@cuiwah.edu.pk',
        password: 'Long-enough1',
        fullName: 'Ali',
        age: 20,
        department: 'cs',
      ),
      throwsA(
        isA<AuthError>().having(
          (e) => e.failure,
          'failure',
          AuthFailure.emailTaken,
        ),
      ),
    );
    expect(auth.isLoggedIn, isFalse);
    expect(store.value, isNull);
  });

  test('wrong password and unknown email are told apart', () async {
    backend.accounts['a@cuiwah.edu.pk'] = 'right-password';
    final auth = service();
    await expectLater(
      auth.signIn(email: 'a@cuiwah.edu.pk', password: 'wrong-password'),
      throwsA(
        isA<AuthError>().having(
          (e) => e.failure,
          'failure',
          AuthFailure.wrongPassword,
        ),
      ),
    );
    await expectLater(
      auth.signIn(email: 'b@cuiwah.edu.pk', password: 'whatever'),
      throwsA(
        isA<AuthError>().having(
          (e) => e.failure,
          'failure',
          AuthFailure.unknownEmail,
        ),
      ),
    );
    expect(auth.isLoggedIn, isFalse);
    await auth.signIn(email: 'a@cuiwah.edu.pk', password: 'right-password');
    expect(auth.isLoggedIn, isTrue);
  });

  test('no backend (offline) → a friendly "other" error', () async {
    final auth = DevAuthService(
      dio: Dio(BaseOptions(baseUrl: 'http://127.0.0.1:9')),
      store: store,
    );
    await expectLater(
      auth.signIn(email: 'a@cuiwah.edu.pk', password: 'x'),
      throwsA(
        isA<AuthError>().having((e) => e.failure, 'failure', AuthFailure.other),
      ),
    );
  });

  test('session restore after an app restart', () async {
    backend.accounts['a@cuiwah.edu.pk'] = 'pw123456';
    final first = service();
    await first.signIn(email: 'a@cuiwah.edu.pk', password: 'pw123456');

    // "Restart": a new service on the same secure storage.
    final second = service();
    expect(second.isLoggedIn, isFalse);
    await second.restore();
    expect(second.isLoggedIn, isTrue);
    expect(second.accessToken, first.accessToken);
    expect(second.email, 'a@cuiwah.edu.pk');
    expect(backend.requests, hasLength(1)); // no new login call
  });

  test('an expired or broken saved session starts logged out', () async {
    store.value = jsonEncode({
      'token': token(
        expires: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
      'email': 'a@cuiwah.edu.pk',
    });
    final auth = service();
    await auth.restore();
    expect(auth.isLoggedIn, isFalse);
    expect(store.value, isNull);

    store.value = 'not json';
    await auth.restore();
    expect(auth.isLoggedIn, isFalse);
    expect(store.value, isNull);
  });

  test('logout clears the token and the saved session', () async {
    final auth = service();
    await auth.continueAsTestStudent();
    expect(auth.isLoggedIn, isTrue);
    final changes = <void>[];
    auth.changes.listen(changes.add);
    await auth.signOut();
    expect(auth.isLoggedIn, isFalse);
    expect(auth.accessToken, isNull);
    expect(store.value, isNull);
    await Future<void>.delayed(Duration.zero);
    expect(changes, hasLength(1));

    final restarted = service();
    await restarted.restore();
    expect(restarted.isLoggedIn, isFalse);
  });

  test('the test-student button is only offered when allowed', () {
    expect(service().canUseTestStudent, isFalse);
    expect(
      DevAuthService(
        dio: Dio(),
        store: store,
        testStudentAllowed: true,
      ).canUseTestStudent,
      isTrue,
    );
  });
}

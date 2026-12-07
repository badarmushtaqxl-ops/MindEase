import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/auth/auth_service.dart';

class FakeTokens implements TokenSource {
  FakeTokens({this.token = 'old', this.refreshWorks = true});

  String? token;
  bool refreshWorks;
  int refreshCalls = 0;
  bool signedOut = false;

  @override
  String? get accessToken => token;

  @override
  Future<bool> refresh() async {
    refreshCalls++;
    if (refreshWorks) token = 'new';
    return refreshWorks;
  }

  @override
  Future<void> signOut() async => signedOut = true;
}

/// Answers each request with the next queued (status, json) pair and records
/// the Authorization header it saw.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.replies);

  final List<(int, Object)> replies;
  final seenAuth = <String?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seenAuth.add(options.headers['Authorization'] as String?);
    final (status, body) = replies.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient makeClient(FakeTokens tokens, FakeAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  return ApiClient(baseUrl: 'http://test', tokens: tokens, dio: dio);
}

void main() {
  test('sends the Supabase token as a Bearer header', () async {
    final adapter = FakeAdapter([
      (200, {'role': 'student'}),
    ]);
    final api = makeClient(FakeTokens(), adapter);

    final data = await api.get('/api/v1/me');

    expect(data, {'role': 'student'});
    expect(adapter.seenAuth.single, 'Bearer old');
  });

  test('on 401 refreshes once and retries with the new token', () async {
    final tokens = FakeTokens();
    final adapter = FakeAdapter([
      (
        401,
        {
          'error': {'code': 'invalid_token', 'message': 'expired'},
        },
      ),
      (200, {'ok': true}),
    ]);
    final api = makeClient(tokens, adapter);

    final data = await api.get('/api/v1/me');

    expect(data, {'ok': true});
    expect(tokens.refreshCalls, 1);
    expect(adapter.seenAuth, ['Bearer old', 'Bearer new']);
    expect(tokens.signedOut, isFalse);
  });

  test(
    'on 401 with failed refresh logs out and throws the backend error',
    () async {
      final tokens = FakeTokens(refreshWorks: false);
      final adapter = FakeAdapter([
        (
          401,
          {
            'error': {
              'code': 'invalid_token',
              'message': 'Your session has expired.',
            },
          },
        ),
      ]);
      final api = makeClient(tokens, adapter);

      await expectLater(
        api.get('/api/v1/me'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'invalid_token')
              .having((e) => e.statusCode, 'status', 401),
        ),
      );
      expect(tokens.signedOut, isTrue);
    },
  );

  test('a second 401 after the retry does not loop', () async {
    final tokens = FakeTokens();
    final adapter = FakeAdapter([
      (
        401,
        {
          'error': {'code': 'invalid_token', 'message': 'a'},
        },
      ),
      (
        401,
        {
          'error': {'code': 'invalid_token', 'message': 'b'},
        },
      ),
    ]);
    final api = makeClient(tokens, adapter);

    await expectLater(api.get('/x'), throwsA(isA<ApiException>()));
    expect(tokens.refreshCalls, 1);
  });

  test('parses the standard error shape for other errors', () async {
    final adapter = FakeAdapter([
      (
        403,
        {
          'error': {'code': 'wrong_role', 'message': 'Not for your role.'},
        },
      ),
    ]);
    final api = makeClient(FakeTokens(), adapter);

    await expectLater(
      api.post('/api/v1/checkins/today'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'wrong_role')
            .having((e) => e.message, 'message', 'Not for your role.'),
      ),
    );
  });

  test('unknown error body becomes a friendly generic error', () async {
    final adapter = FakeAdapter([(500, 'oops')]);
    final api = makeClient(FakeTokens(), adapter);

    await expectLater(
      api.get('/x'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'error')),
    );
  });

  test('putForm sends multipart with the token (thumbnail upload)', () async {
    String? method;
    String? type;
    final dio = Dio()
      ..httpClientAdapter = _Recorder((o) {
        method = o.method;
        type = o.contentType;
        return ResponseBody.fromString(
          jsonEncode({'size': 3}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
    final api = ApiClient(
      baseUrl: 'http://test',
      tokens: FakeTokens(),
      dio: dio,
    );
    final r = await api.putForm(
      '/x',
      FormData.fromMap({
        'file': MultipartFile.fromBytes([1, 2, 3]),
      }),
    );
    expect(r, {'size': 3});
    expect(method, 'PUT');
    expect(type, startsWith('multipart/form-data'));
  });

  test('getBytes returns the raw bytes (a thumbnail)', () async {
    final dio = Dio()
      ..httpClientAdapter = _Recorder(
        (_) => ResponseBody.fromBytes(
          [137, 80, 78, 71],
          200,
          headers: {
            Headers.contentTypeHeader: ['image/png'],
          },
        ),
      );
    final api = ApiClient(
      baseUrl: 'http://test',
      tokens: FakeTokens(),
      dio: dio,
    );
    expect(await api.getBytes('/t'), [137, 80, 78, 71]);
  });
}

class _Recorder implements HttpClientAdapter {
  _Recorder(this.answer);

  final ResponseBody Function(RequestOptions) answer;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}

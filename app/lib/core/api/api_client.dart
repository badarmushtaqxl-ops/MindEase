import 'package:dio/dio.dart';

import '../auth/auth_service.dart';

/// Error from the backend, in its standard shape (MASTER-PLAN §19):
///   { "error": { "code": "not_logged_in", "message": "Please log in." } }
/// Screens translate [code]; [message] is the backend's English text.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
  });

  final String code;
  final String message;
  final int? statusCode;

  static const network = 'network_error';
  static const timeout = 'timeout';

  /// The device has no network: the request was not even started.
  static const offline = 'offline';

  bool get isNetwork => code == network || code == timeout || code == offline;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// The ONLY way the app talks to MindEase data: HTTP to FastAPI with the
/// Supabase access token. On a 401 it refreshes the session once and retries;
/// if that fails, it logs the user out (MASTER-PLAN §8.3).
class ApiClient {
  ApiClient({
    required String baseUrl,
    required this._tokens,
    Dio? dio,
    this.isOffline,
    this.onReached,
    this.onUnreachable,
  }) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = const Duration(seconds: 10)
      ..receiveTimeout = const Duration(seconds: 20)
      ..contentType = Headers.jsonContentType
      ..responseType = ResponseType.json;
    _dio.interceptors.add(
      QueuedInterceptorsWrapper(onRequest: _addToken, onError: _refreshOn401),
    );
  }

  final Dio _dio;
  final TokenSource _tokens;

  /// The network status (core/network): true → fail at once with
  /// [ApiException.offline] instead of waiting for a timeout.
  final bool Function()? isOffline;

  /// Told after every request: the server answered / could not be reached.
  final void Function()? onReached;
  final void Function()? onUnreachable;

  static const _retriedKey = 'mindease_retried';

  void _addToken(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokens.accessToken;
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  Future<void> _refreshOn401(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final req = err.requestOptions;
    if (err.response?.statusCode != 401 || req.extra[_retriedKey] == true) {
      return handler.next(err);
    }
    if (await _tokens.refresh()) {
      req.extra[_retriedKey] = true;
      req.headers['Authorization'] = 'Bearer ${_tokens.accessToken}';
      try {
        // A separate Dio (same connection adapter, no interceptors): retrying on
        // _dio inside a queued interceptor could deadlock on a second 401.
        final retry = Dio(_dio.options)
          ..httpClientAdapter = _dio.httpClientAdapter;
        return handler.resolve(await retry.fetch<dynamic>(req));
      } on DioException catch (e) {
        return handler.next(e);
      }
    }
    await _tokens.signOut();
    handler.next(err);
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<dynamic>(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? body}) =>
      _send(() => _dio.post<dynamic>(path, data: body));

  /// File upload (multipart). [timeout]: for slow server work, e.g. speech
  /// to text of a 2-minute voice note on a CPU.
  Future<dynamic> postForm(
    String path,
    FormData form, {
    Duration timeout = const Duration(seconds: 200),
  }) => _send(
    () => _dio.post<dynamic>(
      path,
      data: form,
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        receiveTimeout: timeout,
        sendTimeout: timeout,
      ),
    ),
  );

  Future<dynamic> put(String path, {Object? body}) =>
      _send(() => _dio.put<dynamic>(path, data: body));

  /// File upload with PUT (multipart), e.g. a content thumbnail.
  Future<dynamic> putForm(String path, FormData form) => _send(
    () => _dio.put<dynamic>(
      path,
      data: form,
      options: Options(contentType: Headers.multipartFormDataContentType),
    ),
  );

  /// Raw bytes (a picture behind login, e.g. a content thumbnail).
  Future<List<int>> getBytes(String path) async {
    final data = await _send(
      () => _dio.get<dynamic>(
        path,
        options: Options(responseType: ResponseType.bytes),
      ),
    );
    return (data as List).cast<int>();
  }

  Future<dynamic> patch(String path, {Object? body}) =>
      _send(() => _dio.patch<dynamic>(path, data: body));

  Future<dynamic> delete(String path) =>
      _send(() => _dio.delete<dynamic>(path));

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    if (isOffline?.call() ?? false) {
      throw const ApiException(
        code: ApiException.offline,
        message: 'No internet connection. Please connect and try again.',
      );
    }
    try {
      final r = await call();
      onReached?.call();
      return r.data;
    } on DioException catch (e) {
      if (e.response != null) {
        onReached?.call();
      } else if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout) {
        onUnreachable?.call();
      }
      throw toApiException(e);
    }
  }

  static ApiException toApiException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          code: ApiException.timeout,
          message: 'The server is taking too long. Please try again.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          code: ApiException.network,
          message: 'Cannot reach the MindEase server. Check your internet and try again.',
        );
      default:
        break;
    }
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      return ApiException(
        code: '${err['code'] ?? 'error'}',
        message: '${err['message'] ?? 'Something went wrong.'}',
        statusCode: status,
      );
    }
    return ApiException(
      code: 'error',
      message: 'Something went wrong. Please try again.',
      statusCode: status,
    );
  }
}

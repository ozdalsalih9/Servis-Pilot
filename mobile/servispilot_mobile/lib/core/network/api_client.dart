import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:servispilot_mobile/features/auth/models/session_data.dart';

typedef BaseUrlProvider = String? Function();
typedef AccessTokenProvider = String? Function();
typedef RefreshTokenProvider = String? Function();
typedef RefreshSessionHandler = Future<SessionData> Function(
    String refreshToken);
typedef SessionPersistHandler = Future<void> Function(SessionData session);
typedef UnauthorizedHandler = Future<void> Function(ApiException? reason);

class ApiClient {
  ApiClient({
    required BaseUrlProvider baseUrlProvider,
    required AccessTokenProvider accessTokenProvider,
    required RefreshTokenProvider refreshTokenProvider,
    required RefreshSessionHandler refreshSession,
    required SessionPersistHandler onSessionRefreshed,
    required UnauthorizedHandler onUnauthorized,
  })  : _baseUrlProvider = baseUrlProvider,
        _accessTokenProvider = accessTokenProvider,
        _refreshTokenProvider = refreshTokenProvider,
        _refreshSession = refreshSession,
        _onSessionRefreshed = onSessionRefreshed,
        _onUnauthorized = onUnauthorized {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
      ),
    );
  }

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );
  final BaseUrlProvider _baseUrlProvider;
  final AccessTokenProvider _accessTokenProvider;
  final RefreshTokenProvider _refreshTokenProvider;
  final RefreshSessionHandler _refreshSession;
  final SessionPersistHandler _onSessionRefreshed;
  final UnauthorizedHandler _onUnauthorized;

  Future<SessionData>? _refreshFuture;

  Future<dynamic> getJson(
    String path, {
    bool authorized = true,
  }) async {
    return _sendWithTransientRetry<dynamic>(
      () async {
        final response = await _dio.get<dynamic>(
          path,
          options: Options(
            extra: {'authorized': authorized},
            contentType: null,
          ),
        );

        return response.data;
      },
    );
  }

  Future<List<int>> getBytes(
    String path, {
    bool authorized = true,
  }) {
    return _sendWithTransientRetry<List<int>>(
      () async {
        final response = await _dio.get<List<int>>(
          path,
          options: Options(
            extra: {'authorized': authorized},
            responseType: ResponseType.bytes,
            contentType: null,
          ),
        );

        return response.data ?? const <int>[];
      },
    );
  }

  Future<dynamic> postJson(
    String path, {
    required Object? body,
    bool authorized = true,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: body,
        options: Options(extra: {'authorized': authorized}),
      );

      return response.data;
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  Future<dynamic> patchJson(
    String path, {
    required Object? body,
    bool authorized = true,
  }) async {
    try {
      final response = await _dio.patch<dynamic>(
        path,
        data: body,
        options: Options(extra: {'authorized': authorized}),
      );

      return response.data;
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  Future<void> deleteJson(
    String path, {
    bool authorized = true,
  }) async {
    try {
      await _dio.delete<dynamic>(
        path,
        options: Options(extra: {'authorized': authorized}),
      );
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  Future<dynamic> postMultipart(
    String path, {
    required String fieldName,
    required List<int> bytes,
    required String fileName,
    required String contentType,
    bool authorized = true,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: FormData.fromMap({
          fieldName: MultipartFile.fromBytes(
            bytes,
            filename: fileName,
            contentType: _parseMediaType(contentType),
          ),
        }),
        options: Options(extra: {'authorized': authorized}),
        onSendProgress: onSendProgress,
      );

      return response.data;
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  void _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    final baseUrl = _baseUrlProvider();
    if (baseUrl == null || baseUrl.isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: 'Sunucu adresi ayarlanmadi.',
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: 400,
            data: {'detail': 'Sunucu adresi ayarlanmadi.'},
          ),
        ),
      );
      return;
    }

    options.baseUrl = baseUrl;

    final authorized = options.extra['authorized'] != false;
    if (authorized) {
      final accessToken = _accessTokenProvider();
      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }

    handler.next(options);
  }

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_shouldRefresh(error)) {
      handler.next(error);
      return;
    }

    try {
      await _refreshAccessToken();
      final clonedResponse = await _retry(error.requestOptions);
      handler.resolve(clonedResponse);
    } on ApiException catch (refreshError) {
      await _onUnauthorized(refreshError);
      handler.next(error);
    } on DioException catch (retryError) {
      await _onUnauthorized(_mapError(retryError));
      handler.next(retryError);
    } catch (_) {
      await _onUnauthorized(
          const ApiException(401, 'Oturum suresi doldu. Tekrar giris yapin.'));
      handler.next(error);
    }
  }

  bool _shouldRefresh(DioException error) {
    final request = error.requestOptions;
    final statusCode = error.response?.statusCode ?? 0;
    final authorized = request.extra['authorized'] != false;
    final alreadyRetried = request.extra['retried'] == true;
    final isRefreshRequest = request.path.contains('/api/auth/refresh');
    final isMultipart = request.data is FormData;

    return statusCode == 401 &&
        authorized &&
        !alreadyRetried &&
        !isRefreshRequest &&
        !isMultipart;
  }

  Future<void> _refreshAccessToken() async {
    if (_refreshFuture != null) {
      final existingSession = await _refreshFuture!;
      await _onSessionRefreshed(existingSession);
      return;
    }

    final refreshToken = _refreshTokenProvider();
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const ApiException(401, 'Oturum suresi doldu. Tekrar giris yapin.');
    }

    _refreshFuture = _refreshSession(refreshToken);

    try {
      final refreshedSession = await _refreshFuture!;
      await _onSessionRefreshed(refreshedSession);
    } finally {
      _refreshFuture = null;
    }
  }

  Future<Response<dynamic>> _retry(RequestOptions request) {
    final accessToken = _accessTokenProvider();
    final headers = Map<String, dynamic>.from(request.headers);
    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }

    final options = Options(
      method: request.method,
      headers: headers,
      responseType: request.responseType,
      contentType: request.contentType,
      extra: {
        ...request.extra,
        'retried': true,
      },
    );

    return _dio.request<dynamic>(
      request.path,
      data: request.data,
      queryParameters: request.queryParameters,
      options: options,
    );
  }

  MediaType? _parseMediaType(String raw) {
    final parts = raw.split('/');
    if (parts.length != 2) {
      return null;
    }

    return MediaType(parts[0], parts[1]);
  }

  Future<T> _sendWithTransientRetry<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      if (!_shouldRetryTransient(error)) {
        throw _mapError(error);
      }

      await Future<void>.delayed(const Duration(milliseconds: 650));

      try {
        return await request();
      } on DioException catch (retryError) {
        throw _mapError(retryError);
      }
    }
  }

  bool _shouldRetryTransient(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError;
  }

  ApiException _mapError(DioException error) {
    final response = error.response;
    final statusCode = response?.statusCode ?? 0;
    final data = response?.data;

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const ApiException(0, 'Sunucuya ulasilamadi');
    }

    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      final title = data['title'];
      if (detail is String && detail.isNotEmpty) {
        return ApiException(statusCode, detail);
      }
      if (title is String && title.isNotEmpty) {
        return ApiException(statusCode, title);
      }
    }

    return ApiException(statusCode, 'Istek basarisiz oldu');
  }
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

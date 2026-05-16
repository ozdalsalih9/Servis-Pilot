import 'package:dio/dio.dart';
import 'package:servispilot_mobile/core/network/api_client.dart';
import 'package:servispilot_mobile/core/storage/server_config_store.dart';
import 'package:servispilot_mobile/core/storage/session_store.dart';
import 'package:servispilot_mobile/features/auth/models/authenticated_user.dart';
import 'package:servispilot_mobile/features/auth/models/session_data.dart';

class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required SessionStore sessionStore,
    required ServerConfigStore serverConfigStore,
  })  : _apiClient = apiClient,
        _sessionStore = sessionStore,
        _serverConfigStore = serverConfigStore;

  final ApiClient _apiClient;
  final SessionStore _sessionStore;
  final ServerConfigStore _serverConfigStore;

  bool get hasConfiguredServer => _serverConfigStore.hasConfiguredServer;

  Future<SessionData?> restoreSession() => _sessionStore.read();

  Future<void> persistSession(SessionData session) =>
      _sessionStore.write(session);

  Future<void> clearSession() => _sessionStore.clear();

  Future<SessionData> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _authDio().post<Map<String, dynamic>>(
        '/api/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      return SessionData.fromJson(_readBody(response));
    } on DioException catch (error) {
      throw _mapError(
        error,
        unauthorizedMessage: 'Giris bilgileri hatali',
      );
    }
  }

  Future<SessionData> refresh(String refreshToken) async {
    try {
      final response = await _authDio().post<Map<String, dynamic>>(
        '/api/auth/refresh',
        data: {
          'refreshToken': refreshToken,
        },
      );

      return SessionData.fromJson(_readBody(response));
    } on DioException catch (error) {
      throw _mapError(
        error,
        unauthorizedMessage: 'Oturum suresi doldu. Tekrar giris yapin.',
      );
    }
  }

  Future<AuthenticatedUser> me() async {
    final response =
        await _apiClient.getJson('/api/auth/me') as Map<String, dynamic>;
    return AuthenticatedUser.fromJson(response);
  }

  Dio _authDio() {
    final baseUrl = _serverConfigStore.currentBaseUrl;
    if (baseUrl == null || baseUrl.isEmpty) {
      throw const ApiException(0, 'Sunucu ayari eksik');
    }

    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      ),
    );
  }

  Map<String, dynamic> _readBody(Response<Map<String, dynamic>> response) {
    return response.data ?? <String, dynamic>{};
  }

  ApiException _mapError(
    DioException error, {
    String unauthorizedMessage = 'Yetkiniz yok',
  }) {
    final statusCode = error.response?.statusCode ?? 0;
    final data = error.response?.data;

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const ApiException(0, 'Sunucuya ulasilamadi');
    }

    if (statusCode == 401) {
      return ApiException(statusCode, unauthorizedMessage);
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

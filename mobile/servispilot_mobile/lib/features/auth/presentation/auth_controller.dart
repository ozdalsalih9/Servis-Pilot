import 'package:flutter/foundation.dart';
import 'package:servispilot_mobile/core/network/api_client.dart';
import 'package:servispilot_mobile/features/auth/data/auth_repository.dart';
import 'package:servispilot_mobile/features/auth/models/session_data.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository);

  final AuthRepository _repository;

  SessionData? _session;
  bool _isInitialized = false;
  bool _isBusy = false;
  String? _errorMessage;

  bool get isInitialized => _isInitialized;
  bool get isBusy => _isBusy;
  bool get isAuthenticated => _session != null;
  String? get accessToken => _session?.accessToken;
  String? get refreshToken => _session?.refreshToken;
  String? get errorMessage => _errorMessage;
  SessionData? get session => _session;

  Future<void> bootstrap() async {
    if (_isBusy) {
      return;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!_repository.hasConfiguredServer) {
        _session = null;
        _isInitialized = true;
        return;
      }

      final restored = await _repository.restoreSession();
      if (restored == null) {
        _session = null;
        _isInitialized = true;
        return;
      }

      _session = restored;

      try {
        final me = await _repository.me();
        _session = _session!.copyWith(user: me);
        await _repository.persistSession(_session!);
      } on ApiException catch (error) {
        if (error.statusCode == 401) {
          try {
            final refreshed = await _repository.refresh(restored.refreshToken);
            _session = refreshed;
            await _repository.persistSession(refreshed);

            final me = await _repository.me();
            _session = _session!.copyWith(user: me);
            await _repository.persistSession(_session!);
          } on ApiException catch (refreshError) {
            await handleUnauthorized(refreshError);
          }
        } else if (error.statusCode == 0) {
          _errorMessage = 'Sunucuya ulasilamadi';
        } else {
          _errorMessage = 'Oturum dogrulanamadi';
        }
      }

      _isInitialized = true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _errorMessage = null;
    _isBusy = true;
    notifyListeners();

    try {
      final session = await _repository.login(email: email, password: password);
      _session = session;
      await _repository.persistSession(session);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isBusy = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> acceptRefreshedSession(SessionData session) async {
    _session = session;
    _errorMessage = null;
    await _repository.persistSession(session);
    notifyListeners();
  }

  Future<void> handleUnauthorized([ApiException? error]) async {
    _session = null;
    _errorMessage = error?.statusCode == 0
        ? 'Sunucuya ulasilamadi'
        : 'Oturum suresi doldu. Tekrar giris yapin.';
    await _repository.clearSession();
    notifyListeners();
  }

  Future<void> resetForServerChange() async {
    _session = null;
    _errorMessage = null;
    _isInitialized = true;
    await _repository.clearSession();
    notifyListeners();
  }

  Future<void> logout() async {
    _session = null;
    _errorMessage = null;
    await _repository.clearSession();
    notifyListeners();
  }
}

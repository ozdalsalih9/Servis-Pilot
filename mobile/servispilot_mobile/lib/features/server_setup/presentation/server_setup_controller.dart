import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:servispilot_mobile/core/storage/server_config_store.dart';

class ServerSetupController extends ChangeNotifier {
  ServerSetupController(this._store);

  final ServerConfigStore _store;

  bool _isInitialized = false;
  bool _isBusy = false;
  String? _errorMessage;
  String? _successMessage;

  bool get isInitialized => _isInitialized;
  bool get isBusy => _isBusy;
  bool get hasConfiguredServer => _store.hasConfiguredServer;
  String? get serverUrl => _store.currentBaseUrl;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  Future<void> bootstrap() async {
    if (_isInitialized) {
      return;
    }

    await _store.bootstrap();
    _isInitialized = true;
    notifyListeners();
  }

  String seedValue() => _store.seedValue();

  Future<bool> saveServerUrl(String rawValue) async {
    _isBusy = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final normalized = await _probe(rawValue);
      await _store.save(normalized);
      _successMessage = 'Sunucu kaydedildi: $normalized';
      return true;
    } on FormatException catch (error) {
      _errorMessage = error.message.toString();
      return false;
    } on DioException catch (_) {
      _errorMessage = 'Sunucuya ulasilamadi';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> clear() async {
    _errorMessage = null;
    _successMessage = null;
    await _store.clear();
    notifyListeners();
  }

  Future<bool> testConnection(String rawValue) async {
    _isBusy = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      await _probe(rawValue);
      _successMessage = 'Sunucuya baglanildi';
      return true;
    } on FormatException catch (error) {
      _errorMessage = error.message.toString();
      return false;
    } on DioException catch (_) {
      _errorMessage = 'Sunucuya ulasilamadi';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String> _probe(String rawValue) async {
    final normalized = ServerConfigStore.normalize(rawValue);
    final dio = Dio(
      BaseOptions(
        baseUrl: normalized,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

    await dio.get<dynamic>('/health/live');
    return normalized;
  }
}

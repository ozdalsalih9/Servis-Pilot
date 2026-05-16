import 'package:shared_preferences/shared_preferences.dart';
import 'package:servispilot_mobile/core/config/app_config.dart';

class ServerConfigStore {
  static const _serverUrlKey = 'servispilot.server_url';

  String? _currentBaseUrl;

  String? get currentBaseUrl => _currentBaseUrl;
  bool get hasConfiguredServer =>
      _currentBaseUrl != null && _currentBaseUrl!.isNotEmpty;

  Future<void> bootstrap() async {
    final preferences = await SharedPreferences.getInstance();
    _currentBaseUrl = preferences.getString(_serverUrlKey);
  }

  Future<String> save(String rawValue) async {
    final normalized = normalize(rawValue);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_serverUrlKey, normalized);
    _currentBaseUrl = normalized;
    return normalized;
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_serverUrlKey);
    _currentBaseUrl = null;
  }

  static String normalize(String rawValue) {
    var value = rawValue.trim();
    if (value.isEmpty) {
      throw const FormatException('Sunucu adresi zorunlu.');
    }

    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      if (value.contains('localhost') || value.contains('10.0.2.2')) {
        value = 'http://$value';
      } else {
        value = 'https://$value';
      }
    }

    final parsed = Uri.tryParse(value);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
      throw const FormatException('Gecerli bir sunucu adresi girin.');
    }

    var normalized = parsed.toString();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }

    return normalized;
  }

  String seedValue() => _currentBaseUrl ?? AppConfig.defaultServerUrl;
}

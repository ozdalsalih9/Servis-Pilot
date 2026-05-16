import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:servispilot_mobile/features/auth/models/session_data.dart';

class SessionStore {
  SessionStore({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _sessionKey = 'servispilot.session';

  final FlutterSecureStorage _secureStorage;

  Future<SessionData?> read() async {
    final raw = await _secureStorage.read(key: _sessionKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return SessionData.fromJson(decoded);
  }

  Future<void> write(SessionData session) {
    return _secureStorage.write(
      key: _sessionKey,
      value: jsonEncode(session.toJson()),
    );
  }

  Future<void> clear() {
    return _secureStorage.delete(key: _sessionKey);
  }
}

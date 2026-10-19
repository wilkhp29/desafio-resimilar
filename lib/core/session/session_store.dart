import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStore {
  SessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static const _tokenKey = 'resimilar.session.token';
  static const _phoneKey = 'resimilar.session.phone';

  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<String?> readPhone() => _storage.read(key: _phoneKey);
  Future<void> save(String token, String phone) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _phoneKey, value: phone);
  }

  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _phoneKey);
  }
}

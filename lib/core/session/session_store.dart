import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kDebugMode, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStore {
  SessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage(),
      _useInMemoryOnMissingEntitlement =
          kDebugMode && !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  final FlutterSecureStorage _storage;
  final bool _useInMemoryOnMissingEntitlement;
  final Map<String, String> _debugValues = {};
  bool _usingDebugValues = false;
  static const _tokenKey = 'resimilar.session.token';
  static const _phoneKey = 'resimilar.session.phone';

  Future<String?> readToken() => _read(_tokenKey);
  Future<String?> readPhone() => _read(_phoneKey);

  Future<void> save(String token, String phone) async {
    if (_usingDebugValues) {
      _debugValues
        ..[_tokenKey] = token
        ..[_phoneKey] = phone;
      return;
    }
    try {
      await _storage.write(key: _tokenKey, value: token);
      await _storage.write(key: _phoneKey, value: phone);
    } on PlatformException catch (error) {
      if (!_canUseDebugValues(error)) rethrow;
      _usingDebugValues = true;
      _debugValues
        ..[_tokenKey] = token
        ..[_phoneKey] = phone;
    }
  }

  Future<void> clear() async {
    if (_usingDebugValues) {
      _debugValues.clear();
      return;
    }
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _phoneKey);
    } on PlatformException catch (error) {
      if (!_canUseDebugValues(error)) rethrow;
      _usingDebugValues = true;
      _debugValues.clear();
    }
  }

  Future<String?> _read(String key) async {
    if (_usingDebugValues) return _debugValues[key];
    try {
      return await _storage.read(key: key);
    } on PlatformException catch (error) {
      if (!_canUseDebugValues(error)) rethrow;
      _usingDebugValues = true;
      return _debugValues[key];
    }
  }

  bool _canUseDebugValues(PlatformException error) =>
      _useInMemoryOnMissingEntitlement && error.details == -34018;
}

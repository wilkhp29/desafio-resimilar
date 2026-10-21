import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resimilar_challenge/core/session/session_store.dart';

class _FakeSecureStorage extends FlutterSecureStorage {
  final Map<String, String> values = {};
  PlatformException? readError;
  int reads = 0;
  int writes = 0;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    reads++;
    if (readError case final error?) throw error;
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    writes++;
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    values.remove(key);
  }
}

void main() {
  group('SessionStore', () {
    test('uses secure storage when it is available', () async {
      final storage = _FakeSecureStorage();
      final session = SessionStore(storage: storage);

      await session.save('secret-token', '11999999999');

      expect(await session.readToken(), 'secret-token');
      expect(await session.readPhone(), '11999999999');
      expect(storage.writes, 2);
    });

    test(
      'uses memory for this debug session when iOS Keychain lacks an entitlement',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final storage = _FakeSecureStorage()
          ..readError = PlatformException(
            code: 'Unexpected security result code',
            details: -34018,
          );
        final session = SessionStore(storage: storage);

        expect(await session.readToken(), isNull);
        await session.save('debug-token', '11999999999');
        expect(await session.readToken(), 'debug-token');
        expect(await session.readPhone(), '11999999999');
        expect(storage.writes, 0);

        await session.clear();
        expect(await session.readToken(), isNull);
      },
    );

    test('does not hide unrelated secure-storage failures', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final storage = _FakeSecureStorage()
        ..readError = PlatformException(code: 'unexpected');
      final session = SessionStore(storage: storage);

      await expectLater(session.readToken(), throwsA(isA<PlatformException>()));
    });

    test('does not use memory fallback on Android debug', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final storage = _FakeSecureStorage()
        ..readError = PlatformException(
          code: 'Unexpected security result code',
          details: -34018,
        );
      final session = SessionStore(storage: storage);

      await expectLater(session.readToken(), throwsA(isA<PlatformException>()));
    });
  });
}

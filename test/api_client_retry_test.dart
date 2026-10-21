import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resimilar_challenge/core/network/api_client.dart';

void main() {
  test(
    'retries a 429 once after a short delay when Retry-After is absent',
    () async {
      var calls = 0;
      final client = ApiClient(
        retryDelay: Duration.zero,
        client: MockClient((_) async {
          calls++;
          return calls == 1
              ? http.Response(
                  jsonEncode({'error': 'rate_limited', 'message': 'debug'}),
                  429,
                )
              : http.Response(jsonEncode({'ok': true}), 200);
        }),
      );

      final response = await client.get('/test/retry');

      expect(calls, 2);
      expect(response, {'ok': true});
    },
  );

  test('stops after one retry when the server keeps returning 429', () async {
    var calls = 0;
    final client = ApiClient(
      retryDelay: Duration.zero,
      client: MockClient((_) async {
        calls++;
        return http.Response(
          jsonEncode({'error': 'rate_limited', 'message': 'debug'}),
          429,
          headers: {'retry-after': '0'},
        );
      }),
    );

    await expectLater(client.get('/test/retry'), throwsA(isA<ApiFailure>()));
    expect(calls, 2);
  });

  test('normalizes a network error raised by the retry request', () async {
    var calls = 0;
    final client = ApiClient(
      retryDelay: Duration.zero,
      client: MockClient((_) async {
        calls++;
        if (calls == 1) {
          return http.Response(
            jsonEncode({'error': 'rate_limited'}),
            429,
            headers: {'retry-after': '0'},
          );
        }
        throw http.ClientException('network unavailable');
      }),
    );

    await expectLater(
      client.get('/test/retry'),
      throwsA(
        isA<ApiFailure>()
            .having((failure) => failure.isOffline, 'isOffline', isTrue)
            .having((failure) => failure.code, 'code', 'network'),
      ),
    );
    expect(calls, 2);
  });

  test('treats a non-JSON 502 proxy response as offline', () async {
    final client = ApiClient(
      retryDelay: Duration.zero,
      client: MockClient(
        (_) async => http.Response('<html>proxy error</html>', 502),
      ),
    );

    try {
      await client.get('/test/offline');
      fail('Expected the proxy response to fail.');
    } on ApiFailure catch (failure) {
      expect(failure.isOffline, isTrue);
    }
  });

  test('does not classify a malformed successful payload as offline', () async {
    final client = ApiClient(
      client: MockClient((_) async => http.Response('{broken', 200)),
    );

    try {
      await client.get('/test/invalid');
      fail('Expected invalid JSON to fail.');
    } on ApiFailure catch (failure) {
      expect(failure.isOffline, isFalse);
    }
  });
}

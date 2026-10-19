import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resimilar_challenge/core/network/api_client.dart';
import 'package:resimilar_challenge/data/repositories/photo_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cache;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('resimilar-photo-');
  });

  tearDown(() async {
    await cache.delete(recursive: true);
  });

  test('renews only an expired URL and caches the image by photo ID', () async {
    final mediaRequests = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/photos/photo-1/url');
        return http.Response(
          jsonEncode({
            'url': 'https://media.example/photo-1?signature=fresh',
            'expires_at': '2026-10-19T12:00:00-03:00',
          }),
          200,
        );
      }),
    );
    final repository = PhotoRepository(
      api,
      cacheDirectory: () async => cache,
      mediaClient: MockClient((request) async {
        mediaRequests.add(request.url.toString());
        if (request.url.query == 'signature=expired') {
          return http.Response(
            jsonEncode({'error': 'url_expired', 'message': 'debug'}),
            403,
          );
        }
        return http.Response.bytes([1, 2, 3], 200);
      }),
    );

    final image = await repository.image(
      'photo-1',
      'https://media.example/photo-1?signature=expired',
      'session-token',
    );

    expect(image, isNotNull);
    expect(image!.path, contains('photo-1.jpg'));
    expect(await image.readAsBytes(), [1, 2, 3]);
    expect(mediaRequests, [
      'https://media.example/photo-1?signature=expired',
      'https://media.example/photo-1?signature=fresh',
    ]);
    final cached = await repository.image(
      'photo-1',
      'https://media.example/photo-1?signature=another',
      'session-token',
    );
    expect(cached?.path, image.path);
    expect(await cached!.readAsBytes(), [1, 2, 3]);
    expect(mediaRequests, hasLength(2));
  });

  test('encodes server photo IDs before using them in a cache path', () async {
    final repository = PhotoRepository(
      ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
      cacheDirectory: () async => cache,
      mediaClient: MockClient((_) async => http.Response.bytes([7], 200)),
    );

    final image = await repository.image(
      '../outside/photo',
      'https://media.example/photo?signature=valid',
      'session-token',
    );

    expect(image, isNotNull);
    expect(image!.parent.path, cache.path);
  });

  test(
    'clears a failed in-flight request so the next build can retry',
    () async {
      var requests = 0;
      final repository = PhotoRepository(
        ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
        cacheDirectory: () async => cache,
        mediaClient: MockClient((_) async {
          requests++;
          return requests == 1
              ? http.Response('{}', 503)
              : http.Response.bytes([4, 5, 6], 200);
        }),
      );

      expect(
        await repository.image(
          'photo-retry',
          'https://media.example/photo-retry?signature=one',
          'session-token',
        ),
        isNull,
      );
      final retried = await repository.image(
        'photo-retry',
        'https://media.example/photo-retry?signature=two',
        'session-token',
      );

      expect(retried, isNotNull);
      expect(requests, 2);
    },
  );
}

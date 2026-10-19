import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:resimilar_challenge/core/network/api_client.dart';
import 'package:resimilar_challenge/core/session/session_store.dart';
import 'package:resimilar_challenge/data/local/local_database.dart';
import 'package:resimilar_challenge/data/repositories/resimilar_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Database db;
  late LocalDatabase local;
  late ResimilarRepository repository;
  late ApiClient api;
  late Directory tempDir;
  late String dbPath;
  late int batchCalls;
  late List<dynamic> postedChanges;

  setUp(() async {
    sqfliteFfiInit();
    tempDir = await Directory.systemTemp.createTemp('resimilar-outbox-');
    dbPath = '${tempDir.path}/resimilar-test.db';
    db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, _) async {
          await database.execute(
            'CREATE TABLE catalog (id INTEGER PRIMARY KEY CHECK (id=1), version INTEGER NOT NULL, json TEXT NOT NULL)',
          );
          await database.execute(
            'CREATE TABLE answers (code TEXT PRIMARY KEY, json TEXT NOT NULL)',
          );
          await database.execute(
            'CREATE TABLE outbox (code TEXT PRIMARY KEY, json TEXT NOT NULL)',
          );
          await database.execute(
            'CREATE TABLE suggestion (id INTEGER PRIMARY KEY CHECK (id=1), json TEXT NOT NULL)',
          );
          await database.execute(
            'CREATE TABLE profile (id INTEGER PRIMARY KEY CHECK (id=1), json TEXT NOT NULL)',
          );
        },
      ),
    );
    local = LocalDatabase(opener: () async => db);
    batchCalls = 0;
    postedChanges = [];
    final client = MockClient((request) async {
      if (request.method == 'PUT' && request.url.path == '/me/answers/batch') {
        batchCalls++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        postedChanges = body['changes'] as List<dynamic>;
        return http.Response(
          jsonEncode({
            'catalog_version': 1,
            'applied': ['item-a'],
            'rejected': [],
            'answers': [],
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });
    api = ApiClient(client: client);
    repository = ResimilarRepository(
      api,
      SessionStore(),
      local,
      initialToken: 'test-token',
    );
    await local.saveCatalog(1, {'version': 1, 'items': []});
  });

  tearDown(() async {
    await db.close();
    await tempDir.delete(recursive: true);
  });

  test(
    'durably consolidates repeated edits by item and sends one batch request',
    () async {
      await repository.queueAnswer('item-a', {
        'self': ['first'],
      });
      await repository.queueAnswer('item-b', {'hidden': true});
      await repository.queueAnswer('item-a', {
        'self': ['last'],
        'accepted': ['last'],
      });

      final queued = await local.queuedChanges();
      expect(queued, [
        {
          'code': 'item-a',
          'self': ['last'],
          'accepted': ['last'],
        },
        {'code': 'item-b', 'hidden': true},
      ]);

      await db.close();
      db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(version: 1),
      );
      local = LocalDatabase(opener: () async => db);
      repository = ResimilarRepository(
        api,
        SessionStore(),
        local,
        initialToken: 'test-token',
      );
      expect(
        await local.queuedChanges(),
        queued,
        reason: 'the outbox remains after reopening the SQLite database',
      );

      await repository.syncAnswers();
      expect(batchCalls, 1);
      expect(postedChanges, [
        {
          'code': 'item-a',
          'self': ['last'],
          'accepted': ['last'],
        },
        {'code': 'item-b', 'hidden': true},
      ]);
      expect(await local.queuedChanges(), isEmpty);
      await repository.syncAnswers();
      expect(batchCalls, 1);
    },
  );

  test('keeps a newer edit made while an earlier batch is in flight', () async {
    final started = Completer<void>();
    final finishRequest = Completer<void>();
    api = ApiClient(
      client: MockClient((_) async {
        if (!started.isCompleted) started.complete();
        await finishRequest.future;
        return http.Response(
          jsonEncode({
            'catalog_version': 1,
            'applied': ['item-a'],
            'rejected': [],
            'answers': [
              {
                'code': 'item-a',
                'self': ['sent'],
                'accepted': ['option-a'],
              },
            ],
          }),
          200,
        );
      }),
    );
    repository = ResimilarRepository(
      api,
      SessionStore(),
      local,
      initialToken: 'test-token',
    );
    await repository.queueAnswer('item-a', {
      'self': ['sent'],
    });

    final sync = repository.syncAnswers();
    await started.future;
    await repository.queueAnswer('item-a', {
      'self': ['newer'],
      'hidden': true,
    });
    finishRequest.complete();
    await sync;

    expect(await local.queuedChanges(), [
      {
        'code': 'item-a',
        'self': ['newer'],
        'hidden': true,
      },
    ]);
  });
}

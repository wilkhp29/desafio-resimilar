import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  LocalDatabase({this.opener});
  final Future<Database> Function()? opener;
  Database? _database;

  Future<Database> get database async =>
      _database ??= await (opener?.call() ?? _open());

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    return openDatabase(
      p.join(dir.path, 'resimilar.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE catalog (id INTEGER PRIMARY KEY CHECK (id=1), version INTEGER NOT NULL, json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE answers (code TEXT PRIMARY KEY, json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE outbox (code TEXT PRIMARY KEY, json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE suggestion (id INTEGER PRIMARY KEY CHECK (id=1), json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE profile (id INTEGER PRIMARY KEY CHECK (id=1), json TEXT NOT NULL)',
        );
      },
    );
  }

  Future<void> saveCatalog(int version, Map<String, dynamic> catalog) async {
    final db = await database;
    await db.insert('catalog', {
      'id': 1,
      'version': version,
      'json': jsonEncode(catalog),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> readCatalog() async {
    final rows = await (await database).query('catalog', where: 'id=1');
    return rows.isEmpty
        ? null
        : jsonDecode(rows.first['json'] as String) as Map<String, dynamic>;
  }

  Future<int?> catalogVersion() async {
    final rows = await (await database).query(
      'catalog',
      columns: ['version'],
      where: 'id=1',
    );
    return rows.isEmpty ? null : rows.first['version'] as int;
  }

  Future<void> saveAnswers(List<dynamic> answers) async {
    final db = await database;
    final batch = db.batch();
    for (final answer in answers.cast<Map<String, dynamic>>()) {
      batch.insert('answers', {
        'code': answer['code'],
        'json': jsonEncode(answer),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> replaceAnswers(List<dynamic> answers) async {
    final db = await database;
    final batch = db.batch()..delete('answers');
    for (final answer in answers.cast<Map<String, dynamic>>()) {
      batch.insert('answers', {
        'code': answer['code'],
        'json': jsonEncode(answer),
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> readAnswers() async {
    final rows = await (await database).query('answers');
    return rows
        .map((row) => jsonDecode(row['json'] as String) as Map<String, dynamic>)
        .toList();
  }

  Future<void> queueChange(String code, Map<String, dynamic> fields) async {
    final db = await database;
    await db.transaction((transaction) async {
      final rows = await transaction.query(
        'outbox',
        where: 'code=?',
        whereArgs: [code],
      );
      final previous = rows.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(rows.first['json'] as String) as Map<String, dynamic>;
      await transaction.insert('outbox', {
        'code': code,
        'json': jsonEncode({...previous, ...fields}),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<void> acknowledgeChanges(List<Map<String, dynamic>> submitted) async {
    final db = await database;
    await db.transaction((transaction) async {
      for (final sent in submitted) {
        final code = sent['code']?.toString();
        if (code == null) continue;
        final rows = await transaction.query(
          'outbox',
          where: 'code=?',
          whereArgs: [code],
        );
        if (rows.isEmpty) continue;
        final current =
            jsonDecode(rows.first['json'] as String) as Map<String, dynamic>;
        for (final entry in sent.entries) {
          if (entry.key == 'code') continue;
          if (current.containsKey(entry.key) &&
              jsonEncode(current[entry.key]) == jsonEncode(entry.value)) {
            current.remove(entry.key);
          }
        }
        if (current.isEmpty) {
          await transaction.delete(
            'outbox',
            where: 'code=?',
            whereArgs: [code],
          );
        } else {
          await transaction.update(
            'outbox',
            {'json': jsonEncode(current)},
            where: 'code=?',
            whereArgs: [code],
          );
        }
      }
    });
  }

  Future<List<Map<String, dynamic>>> queuedChanges() async {
    final rows = await (await database).query('outbox', orderBy: 'code');
    return rows
        .map(
          (row) => {
            'code': row['code'],
            ...(jsonDecode(row['json'] as String) as Map<String, dynamic>),
          },
        )
        .toList();
  }

  Future<void> clearQueue() async => (await database).delete('outbox');
  Future<void> saveSuggestion(Map<String, dynamic> json) async =>
      (await database).insert('suggestion', {
        'id': 1,
        'json': jsonEncode(json),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
  Future<Map<String, dynamic>?> readSuggestion() async {
    final rows = await (await database).query('suggestion', where: 'id=1');
    return rows.isEmpty
        ? null
        : jsonDecode(rows.first['json'] as String) as Map<String, dynamic>;
  }

  Future<void> clearSuggestion() async => (await database).delete('suggestion');

  Future<void> saveProfile(Map<String, dynamic> json) async =>
      (await database).insert('profile', {
        'id': 1,
        'json': jsonEncode(json),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
  Future<Map<String, dynamic>?> readProfile() async {
    final rows = await (await database).query('profile', where: 'id=1');
    return rows.isEmpty
        ? null
        : jsonDecode(rows.first['json'] as String) as Map<String, dynamic>;
  }

  Future<void> clearAccountData() async {
    final db = await database;
    await db.delete('catalog');
    await db.delete('answers');
    await db.delete('outbox');
    await db.delete('suggestion');
    await db.delete('profile');
  }
}

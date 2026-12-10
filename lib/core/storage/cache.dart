import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// The last lists loaded (feed, « Mes candidatures ») kept on the phone so
/// they open offline (CLAUDE.md §3). Rows are the server's JSON rows. The
/// app keeps them in a local SQLite database ([SqliteListCache]); tests use
/// [MemoryListCache].
abstract interface class ListCache {
  /// The rows saved under [key], or null (none, or unreadable).
  Future<List<Map<String, dynamic>>?> readList(String key);

  /// Replaces what is saved under [key] by [rows].
  Future<void> writeList(String key, List<Map<String, dynamic>> rows);

  /// Forgets every cached list (sign-out: the next person on this phone
  /// must not see them).
  Future<void> clear();
}

/// The local database: one row per saved list in `cached_lists`, its items
/// in order in `cached_rows` (each item as JSON text).
class SqliteListCache implements ListCache {
  SqliteListCache(this._db);

  final Database _db;

  static const fileName = 'debrjournya.db';

  /// Opens the database file in the app's private storage, creating it the
  /// first time. [factory] and [path] are for tests (in-memory database).
  static Future<SqliteListCache> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final db = await f.openDatabase(
      path ?? p.join(await f.getDatabasesPath(), fileName),
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE cached_lists (
              list TEXT PRIMARY KEY,
              saved_at INTEGER NOT NULL
            )''');
          await db.execute('''
            CREATE TABLE cached_rows (
              list TEXT NOT NULL
                REFERENCES cached_lists (list) ON DELETE CASCADE,
              position INTEGER NOT NULL,
              row TEXT NOT NULL,
              PRIMARY KEY (list, position)
            )''');
        },
      ),
    );
    return SqliteListCache(db);
  }

  @override
  Future<List<Map<String, dynamic>>?> readList(String key) async {
    try {
      final saved = await _db.query(
        'cached_lists',
        where: 'list = ?',
        whereArgs: [key],
      );
      if (saved.isEmpty) return null;
      final rows = await _db.query(
        'cached_rows',
        columns: ['row'],
        where: 'list = ?',
        whereArgs: [key],
        orderBy: 'position',
      );
      return [
        for (final r in rows)
          Map<String, dynamic>.from(jsonDecode(r['row']! as String) as Map),
      ];
    } on Object {
      return null;
    }
  }

  @override
  Future<void> writeList(String key, List<Map<String, dynamic>> rows) =>
      _db.transaction((txn) async {
        await txn.delete('cached_lists', where: 'list = ?', whereArgs: [key]);
        await txn.insert('cached_lists', {
          'list': key,
          'saved_at': DateTime.now().millisecondsSinceEpoch,
        });
        final batch = txn.batch();
        for (final (i, row) in rows.indexed) {
          batch.insert('cached_rows', {
            'list': key,
            'position': i,
            'row': jsonEncode(row),
          });
        }
        await batch.commit(noResult: true);
      });

  @override
  Future<void> clear() => _db.delete('cached_lists');

  Future<void> close() => _db.close();
}

/// Lists kept in memory only (tests, and anywhere no database was opened).
class MemoryListCache implements ListCache {
  final _lists = <String, String>{};

  /// The lists saved now (for tests).
  Iterable<String> get keys => _lists.keys;

  @override
  Future<List<Map<String, dynamic>>?> readList(String key) async {
    final raw = _lists[key];
    if (raw == null) return null;
    return [
      for (final row in jsonDecode(raw) as List)
        Map<String, dynamic>.from(row as Map),
    ];
  }

  @override
  Future<void> writeList(String key, List<Map<String, dynamic>> rows) async =>
      _lists[key] = jsonEncode(rows);

  @override
  Future<void> clear() async => _lists.clear();
}

/// The app's cache: the SQLite one, opened in `main()` and injected with
/// `listCacheProvider.overrideWithValue(…)`; in memory otherwise.
final listCacheProvider = Provider<ListCache>((ref) => MemoryListCache());

/// Before the database, the lists were kept in the preferences under
/// `cache.…`: removes them, so no earlier account's lists stay on the phone.
Future<void> dropPreferencesCache(SharedPreferences prefs) async {
  for (final k in prefs.getKeys().where((k) => k.startsWith('cache.'))) {
    await prefs.remove(k);
  }
}

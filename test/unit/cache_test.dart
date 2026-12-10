import 'dart:convert';
import 'dart:io';

import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/storage/cache.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers.dart';

/// The offline cache: the SQLite database the app opens on the phone (run
/// here through the desktop driver), and the in-memory one the tests use.
void main() {
  sqfliteFfiInit();
  final ffi = databaseFactoryFfiNoIsolate;

  /// A fresh database file per test (sqflite hands back the same in-memory
  /// database to every opener, so state would leak between tests).
  Future<SqliteListCache> freshDb() async {
    final dir = await Directory.systemTemp.createTemp('debrjournya_db');
    final db = await SqliteListCache.open(
      factory: ffi,
      path: p.join(dir.path, SqliteListCache.fileName),
    );
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
    return db;
  }

  Future<List<Map<String, dynamic>>> sampleRows() async {
    final posts = await testBackend().feed(
      FakeSeed.student,
      const FeedQuery(kind: PostKind.mission),
    );
    expect(posts, isNotEmpty);
    return [for (final p in posts) p.toRow()];
  }

  for (final (name, make) in [
    ('SQLite', () async => await freshDb() as ListCache),
    ('memory', () async => MemoryListCache() as ListCache),
  ]) {
    group(name, () {
      test('a cached list of posts comes back the same, in order', () async {
        final cache = await make();
        final rows = await sampleRows();
        await cache.writeList('feed', rows);

        final back = (await cache.readList('feed'))!;
        expect(back, rows);
        expect([for (final r in back) Post.fromRow(r).toRow()], rows);
      });

      test('nothing cached → null; an empty list stays empty', () async {
        final cache = await make();
        expect(await cache.readList('feed'), isNull);
        await cache.writeList('feed', []);
        expect(await cache.readList('feed'), isEmpty);
      });

      test('writing again replaces the list; other lists stay', () async {
        final cache = await make();
        await cache.writeList('feed', [
          {'id': 'p1'},
          {'id': 'p2'},
        ]);
        await cache.writeList('applications', [
          {'id': 'a1'},
        ]);
        await cache.writeList('feed', [
          {'id': 'p3'},
        ]);
        expect(await cache.readList('feed'), [
          {'id': 'p3'},
        ]);
        expect(await cache.readList('applications'), [
          {'id': 'a1'},
        ]);
      });

      test('clear() forgets every list (sign-out)', () async {
        final cache = await make();
        await cache.writeList('feed', [
          {'id': 'p1'},
        ]);
        await cache.writeList('applications', [
          {'id': 'a1'},
        ]);
        await cache.clear();
        expect(await cache.readList('feed'), isNull);
        expect(await cache.readList('applications'), isNull);
      });
    });
  }

  test('SQLite: the lists are still there after the app is closed and '
      'opened again', () async {
    final dir = await Directory.systemTemp.createTemp('debrjournya_db');
    addTearDown(() => dir.delete(recursive: true));
    final file = p.join(dir.path, SqliteListCache.fileName);

    final first = await SqliteListCache.open(factory: ffi, path: file);
    await first.writeList('applications', [
      {'id': 'a1', 'status': 'accepted'},
    ]);
    await first.close();

    final second = await SqliteListCache.open(factory: ffi, path: file);
    expect(await second.readList('applications'), [
      {'id': 'a1', 'status': 'accepted'},
    ]);
    await second.close();
  });

  test('SQLite: a damaged row reads as nothing', () async {
    final dir = await Directory.systemTemp.createTemp('debrjournya_db');
    addTearDown(() => dir.delete(recursive: true));
    final file = p.join(dir.path, SqliteListCache.fileName);
    final cache = await SqliteListCache.open(factory: ffi, path: file);
    await cache.writeList('feed', [
      {'id': 'p1'},
    ]);
    await cache.close();

    final raw = await ffi.openDatabase(file);
    await raw.update('cached_rows', {'row': '{not json'});
    await raw.close();

    final again = await SqliteListCache.open(factory: ffi, path: file);
    expect(await again.readList('feed'), isNull);
    await again.close();
  });

  test('the lists kept in the preferences before the database are removed; '
      'the settings stay', () async {
    await resetPrefs({
      'languageCode': 'fr',
      'cache.feed|mission': jsonEncode([
        {'id': 'p1'},
      ]),
      'cache.applications': '[]',
    });
    await dropPreferencesCache(testPrefs!);
    expect(testPrefs!.getKeys(), {'languageCode'});
  });
}

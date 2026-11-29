import 'dart:convert';

import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/storage/cache.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  setUp(() => resetPrefs({'languageCode': 'fr'}));

  test('a cached list of posts comes back the same', () async {
    final posts = await testBackend().feed(
      FakeSeed.student,
      const FeedQuery(kind: PostKind.mission),
    );
    expect(posts, isNotEmpty);
    final cache = JsonCache(testPrefs!);
    await cache.writeList('feed', [for (final p in posts) p.toRow()]);

    final rows = cache.readList('feed')!;
    // Through JSON, as stored on the phone.
    expect(jsonDecode(jsonEncode(rows)), [for (final p in posts) p.toRow()]);
    expect(
      [for (final r in rows) Post.fromRow(r).toRow()],
      [for (final p in posts) p.toRow()],
    );
  });

  test('nothing cached → null; clear() forgets the cache only', () async {
    final cache = JsonCache(testPrefs!);
    expect(cache.readList('feed'), isNull);
    await cache.writeList('feed', [
      {'id': 'p1'},
    ]);
    await cache.clear();
    expect(cache.readList('feed'), isNull);
    expect(testPrefs!.getString('languageCode'), 'fr');
  });

  test('a damaged entry reads as nothing', () async {
    SharedPreferences.setMockInitialValues({'cache.feed': '{not json'});
    final cache = JsonCache(await SharedPreferences.getInstance());
    expect(cache.readList('feed'), isNull);
  });
}

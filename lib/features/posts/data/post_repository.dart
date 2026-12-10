import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/rows.dart';
import '../../../core/backend/session.dart';
import '../../../core/geo/geo.dart';
import '../../../core/supabase/supabase_config.dart';
import '../domain/post.dart';
import '../../../core/storage/cache.dart';

/// Posts: the student feed (B4, B7) and the employer's own posts (C3–C5).
abstract interface class PostRepository {
  /// Open posts that are not over, with the student's match (B4).
  Future<List<Post>> feed(FeedQuery query);

  /// One post the user may see, or null (closed, removed).
  Future<Post?> details(String id);

  /// The employer's posts, newest first, with applicant counts (C4).
  Future<List<Post>> myPosts();

  /// Publishes a post and returns its id.
  Future<String> create(PostDraft draft);

  /// F4 « Modifier »: saves new values (the type stays). Same rules as
  /// [create], and once someone is accepted the dates, hours and pay stay
  /// ([PostHasAcceptedException]); places never go below the accepted
  /// count ([PlacesBelowAcceptedException]).
  Future<void> update(String id, PostDraft draft);

  /// « Clôturer » (C5).
  Future<void> close(String id);

  /// Students within 10 km free at the post's hours (C3 Aperçu).
  Future<int> availableStudents(PostDraft draft);
}

/// Communes whose name matches the search text (the feed also finds posts
/// by place).
List<int> _communes(Geo geo, String search) => search.trim().isEmpty
    ? const []
    : [for (final c in geo.search(search, limit: 200)) c.id];

class SupabasePostRepository implements PostRepository {
  SupabasePostRepository(this._db, this._geo);

  final sb.SupabaseClient _db;
  final Geo _geo;

  static List<Post> _posts(Object? rows) => [
    for (final r in rows! as List) Post.fromRow(r as Map<String, dynamic>),
  ];

  @override
  Future<List<Post>> feed(FeedQuery q) => guardDb(() async {
    final search = q.search.trim();
    final communes = _communes(_geo, search);
    return _posts(
      await _db.rpc(
        'feed',
        params: {
          'p_kind': q.kind.name,
          'p_for_you': q.forYou,
          'p_category': q.category?.name,
          'p_search': search.isEmpty ? null : search,
          'p_communes': communes.isEmpty ? null : communes,
        },
      ),
    );
  });

  @override
  Future<Post?> details(String id) => guardDb(() async {
    final rows = _posts(await _db.rpc('feed', params: {'p_id': id}));
    return rows.isEmpty ? null : rows.first;
  });

  @override
  Future<List<Post>> myPosts() =>
      guardDb(() async => _posts(await _db.rpc('employer_posts')));

  @override
  Future<String> create(PostDraft d) => guardDb(() async {
    final row = await _db
        .from('posts')
        .insert(d.toRow(_db.auth.currentUser!.id))
        .select('id')
        .single();
    return row['id'] as String;
  });

  @override
  Future<void> update(String id, PostDraft d) => guardDb(
    () => _db
        .from('posts')
        .update(
          d.toRow('')
            ..remove('employer_id')
            ..remove('kind'),
        )
        .eq('id', id),
  );

  @override
  Future<void> close(String id) => guardDb(
    () => _db.from('posts').update({'status': 'closed'}).eq('id', id),
  );

  @override
  Future<int> availableStudents(PostDraft d) => guardDb(() async {
    final s = Rows.scheduleRow(d.schedule);
    final count = await _db.rpc(
      'available_students',
      params: {
        'p_commune': d.communeId,
        'p_schedule': s['schedule'],
        'p_date_start': s['date_start'],
        'p_date_end': s['date_end'],
        'p_days': s['days'],
        'p_start': s['start_time'],
        'p_end': s['end_time'],
      },
    );
    return (count as num?)?.toInt() ?? 0;
  });
}

class FakePostRepository implements PostRepository {
  FakePostRepository(this._db, this._uid);

  final FakeBackend _db;
  final String Function() _uid;

  @override
  Future<List<Post>> feed(FeedQuery q) =>
      _db.feed(_uid(), q, communes: _communes(_db.geo, q.search));

  @override
  Future<Post?> details(String id) => _db.post(_uid(), id);

  @override
  Future<List<Post>> myPosts() => _db.myPosts(_uid());

  @override
  Future<String> create(PostDraft d) => _db.createPost(_uid(), d);

  @override
  Future<void> update(String id, PostDraft draft) =>
      _db.updatePost(_uid(), id, draft);

  @override
  Future<void> close(String id) => _db.closePost(_uid(), id);

  @override
  Future<int> availableStudents(PostDraft d) =>
      _db.availableStudents(_uid(), d);
}

final postRepositoryProvider = Provider<PostRepository>((ref) {
  ref.watch(sessionAccountProvider);
  return SupabaseConfig.isConfigured
      ? SupabasePostRepository(
          sb.Supabase.instance.client,
          ref.watch(geoProvider),
        )
      : FakePostRepository(ref.watch(fakeBackendProvider), currentUserId(ref));
});

/// The employer's posts with their applicant counts (C4, C5). Invalidate
/// after publishing or closing one.
final myPostsProvider = FutureProvider<List<Post>>(
  (ref) => ref.watch(postRepositoryProvider).myPosts(),
);

/// A feed page and whether it is the copy saved on the phone (offline).
class FeedResult {
  const FeedResult(this.posts, {this.offline = false});

  final List<Post> posts;
  final bool offline;
}

/// The student feed (B4). Lists without a search are saved on the phone and
/// shown when offline.
final feedProvider = FutureProvider.family<FeedResult, FeedQuery>((
  ref,
  query,
) async {
  final cache = ref.watch(listCacheProvider);
  final key = 'feed|${query.cacheKey}';
  final keep = query.search.trim().isEmpty;
  try {
    final posts = await ref.watch(postRepositoryProvider).feed(query);
    if (keep) {
      await cache.writeList(key, [for (final p in posts) p.toRow()]);
    }
    return FeedResult(posts);
  } on NoConnectionException {
    final rows = keep ? await cache.readList(key) : null;
    if (rows == null) rethrow;
    return FeedResult([for (final r in rows) Post.fromRow(r)], offline: true);
  }
});

/// One post as the student sees it (B7/B8); null when it is gone.
final postDetailsProvider = FutureProvider.family<Post?, String>(
  (ref, id) => ref.watch(postRepositoryProvider).details(id),
);

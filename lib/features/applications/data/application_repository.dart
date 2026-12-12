import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/storage/cache.dart';
import '../../../core/supabase/supabase_config.dart';
import '../domain/application.dart';

/// Applications: a student's (B9, B10) and those an employer receives
/// (C6, C7), and the contact revealed after acceptance (D3).
abstract interface class ApplicationRepository {
  /// [cvLanguage]: the drawn CV joined (F6, `fr` / `ar`), null for none;
  /// [cvFile]: the uploaded PDF joined instead (« CV importé »).
  Future<void> apply(
    String postId,
    String message, {
    String? cvLanguage,
    bool cvFile = false,
  });

  /// The student's applications, newest first.
  Future<List<MyApplication>> mine();

  /// Applications to the employer's posts ([postId] = one post), newest
  /// first.
  Future<List<Applicant>> applicants({String? postId});

  /// Envoyée → Vue, when the employer opens it.
  Future<void> markViewed(String id);

  Future<void> decide(String id, {required bool accept});

  /// The other side's name and phone; null unless accepted.
  Future<Contact?> contact(String applicationId);
}

class SupabaseApplicationRepository implements ApplicationRepository {
  SupabaseApplicationRepository(this._db);

  final sb.SupabaseClient _db;

  static List<Map<String, dynamic>> _rows(Object? rows) => [
    for (final r in rows! as List) r as Map<String, dynamic>,
  ];

  @override
  Future<void> apply(
    String postId,
    String message, {
    String? cvLanguage,
    bool cvFile = false,
  }) => guardDb(
    () => _db.from('applications').insert({
      'post_id': postId,
      'student_id': _db.auth.currentUser!.id,
      'message': message.trim(),
      'cv_language': ?cvLanguage,
      if (cvFile) 'cv_file': true,
    }),
  );

  @override
  Future<List<MyApplication>> mine() => guardDb(
    () async => [
      for (final r in _rows(await _db.rpc('my_applications')))
        MyApplication.fromRow(r),
    ],
  );

  @override
  Future<List<Applicant>> applicants({String? postId}) => guardDb(
    () async => [
      for (final r in _rows(
        await _db.rpc('post_applicants', params: {'p_post': postId}),
      ))
        Applicant.fromRow(r),
    ],
  );

  @override
  Future<void> markViewed(String id) => guardDb(
    () => _db.from('applications').update({'status': 'viewed'}).eq('id', id),
  );

  @override
  Future<void> decide(String id, {required bool accept}) => guardDb(
    () => _db
        .from('applications')
        .update({'status': accept ? 'accepted' : 'declined'})
        .eq('id', id),
  );

  @override
  Future<Contact?> contact(String applicationId) => guardDb(() async {
    final rows = _rows(
      await _db.rpc(
        'application_contact',
        params: {'p_application': applicationId},
      ),
    );
    if (rows.isEmpty || rows.first['phone'] == null) return null;
    return Contact(
      name: rows.first['name'] as String? ?? '',
      phone: rows.first['phone'] as String,
    );
  });
}

class FakeApplicationRepository implements ApplicationRepository {
  FakeApplicationRepository(this._db, this._uid);

  final FakeBackend _db;
  final String Function() _uid;

  @override
  Future<void> apply(
    String postId,
    String message, {
    String? cvLanguage,
    bool cvFile = false,
  }) => _db.apply(
    _uid(),
    postId,
    message,
    cvLanguage: cvLanguage,
    cvFile: cvFile,
  );

  @override
  Future<List<MyApplication>> mine() => _db.myApplications(_uid());

  @override
  Future<List<Applicant>> applicants({String? postId}) =>
      _db.applicants(_uid(), postId: postId);

  @override
  Future<void> markViewed(String id) => _db.markViewed(_uid(), id);

  @override
  Future<void> decide(String id, {required bool accept}) =>
      _db.decide(_uid(), id, accept: accept);

  @override
  Future<Contact?> contact(String applicationId) =>
      _db.contact(_uid(), applicationId);
}

final applicationRepositoryProvider = Provider<ApplicationRepository>((ref) {
  ref.watch(sessionAccountProvider);
  return SupabaseConfig.isConfigured
      ? SupabaseApplicationRepository(sb.Supabase.instance.client)
      : FakeApplicationRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

/// B10's list and whether it is the copy saved on the phone (offline).
class MyApplicationsResult {
  const MyApplicationsResult(this.apps, {this.offline = false});

  final List<MyApplication> apps;
  final bool offline;
}

/// The student's applications, newest first. The last list loaded is kept
/// on the phone so B10 opens offline (CLAUDE.md §3).
final myApplicationsProvider = FutureProvider<MyApplicationsResult>((
  ref,
) async {
  final cache = ref.watch(listCacheProvider);
  const key = 'applications';
  try {
    final apps = await ref.watch(applicationRepositoryProvider).mine();
    await cache.writeList(key, [for (final a in apps) a.toRow()]);
    return MyApplicationsResult(apps);
  } on NoConnectionException {
    final rows = await cache.readList(key);
    if (rows == null) rethrow;
    return MyApplicationsResult([
      for (final r in rows) MyApplication.fromRow(r),
    ], offline: true);
  }
});

/// Applications to the employer's posts: one post, or all of them (null).
final applicantsProvider = FutureProvider.family<List<Applicant>, String?>(
  (ref, postId) =>
      ref.watch(applicationRepositoryProvider).applicants(postId: postId),
);

/// The other side of an accepted application (D3); null otherwise.
final contactProvider = FutureProvider.family<Contact?, String>(
  (ref, applicationId) =>
      ref.watch(applicationRepositoryProvider).contact(applicationId),
);

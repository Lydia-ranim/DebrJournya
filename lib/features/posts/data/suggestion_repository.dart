import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/supabase/supabase_config.dart';
import '../domain/suggestion.dart';

/// C8 « Candidats suggérés » (employer) and the invitations they send
/// (student, B10).
abstract interface class SuggestionRepository {
  /// Students near [postId] (the caller's open post), best match first.
  Future<List<SuggestedStudent>> suggestions(String postId);

  /// « Inviter à postuler ».
  Future<void> invite(String postId, String studentId);

  /// The student's pending invitations, newest first.
  Future<List<Invitation>> myInvitations();
}

class SupabaseSuggestionRepository implements SuggestionRepository {
  SupabaseSuggestionRepository(this._db);

  final sb.SupabaseClient _db;

  static List<Map<String, dynamic>> _rows(Object? rows) => [
    for (final r in rows! as List) r as Map<String, dynamic>,
  ];

  @override
  Future<List<SuggestedStudent>> suggestions(String postId) => guardDb(
    () async => [
      for (final r in _rows(
        await _db.rpc('post_suggestions', params: {'p_post': postId}),
      ))
        SuggestedStudent.fromRow(r),
    ],
  );

  @override
  Future<void> invite(String postId, String studentId) => guardDb(
    () => _db.from('invitations').upsert({
      'post_id': postId,
      'student_id': studentId,
    }, ignoreDuplicates: true),
  );

  @override
  Future<List<Invitation>> myInvitations() => guardDb(
    () async => [
      for (final r in _rows(await _db.rpc('my_invitations')))
        Invitation.fromRow(r),
    ],
  );
}

class FakeSuggestionRepository implements SuggestionRepository {
  FakeSuggestionRepository(this._db, this._uid);

  final FakeBackend _db;
  final String Function() _uid;

  @override
  Future<List<SuggestedStudent>> suggestions(String postId) =>
      _db.suggestions(_uid(), postId);

  @override
  Future<void> invite(String postId, String studentId) =>
      _db.invite(_uid(), postId, studentId);

  @override
  Future<List<Invitation>> myInvitations() => _db.myInvitations(_uid());
}

final suggestionRepositoryProvider = Provider<SuggestionRepository>((ref) {
  ref.watch(sessionAccountProvider);
  return SupabaseConfig.isConfigured
      ? SupabaseSuggestionRepository(sb.Supabase.instance.client)
      : FakeSuggestionRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

/// C8's list for one post (C5 shows its length).
final suggestionsProvider =
    FutureProvider.family<List<SuggestedStudent>, String>(
      (ref, postId) =>
          ref.watch(suggestionRepositoryProvider).suggestions(postId),
    );

/// B10 « Invitations ».
final myInvitationsProvider = FutureProvider<List<Invitation>>(
  (ref) => ref.watch(suggestionRepositoryProvider).myInvitations(),
);

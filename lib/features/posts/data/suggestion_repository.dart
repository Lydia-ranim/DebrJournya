import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/firebase/api.dart';
import '../../../core/firebase/backend_config.dart';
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

class FirebaseSuggestionRepository implements SuggestionRepository {
  FirebaseSuggestionRepository(this._api);

  final Api _api;

  @override
  Future<List<SuggestedStudent>> suggestions(String postId) async => [
    for (final r in await _api.rows('postSuggestions', {'p_post': postId}))
      SuggestedStudent.fromRow(r),
  ];

  @override
  Future<void> invite(String postId, String studentId) =>
      _api.call('invite', {'post_id': postId, 'student_id': studentId});

  @override
  Future<List<Invitation>> myInvitations() async => [
    for (final r in await _api.rows('myInvitations')) Invitation.fromRow(r),
  ];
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
  return BackendConfig.isConfigured
      ? FirebaseSuggestionRepository(Api.instance)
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

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/firebase/api.dart';
import '../../../core/firebase/backend_config.dart';

/// What a D5 « Nous écrire » message is about (`support_messages.subject`).
enum SupportSubject { application, post, account, bug, other }

/// D5 « Nous écrire »: a message to the team (read in the dashboard). At
/// most 5 a day ([TooManyMessagesException]).
abstract interface class SupportRepository {
  Future<void> send(SupportSubject subject, String message);
}

class FirebaseSupportRepository implements SupportRepository {
  FirebaseSupportRepository(this._api);

  final Api _api;

  @override
  Future<void> send(SupportSubject subject, String message) => _api.call(
    'sendSupport',
    {'subject': subject.name, 'message': message.trim()},
  );
}

class FakeSupportRepository implements SupportRepository {
  FakeSupportRepository(this._db, this._uid);

  final FakeBackend _db;
  final String Function() _uid;

  @override
  Future<void> send(SupportSubject subject, String message) =>
      _db.sendSupport(_uid(), subject.name, message);
}

final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  ref.watch(sessionAccountProvider);
  return BackendConfig.isConfigured
      ? FirebaseSupportRepository(Api.instance)
      : FakeSupportRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

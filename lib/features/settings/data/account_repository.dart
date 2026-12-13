import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/firebase/api.dart';
import '../../../core/firebase/backend_config.dart';

/// Account-wide actions (D2).
abstract interface class AccountRepository {
  /// Deletes the account and everything attached to it (Law 18-07). The
  /// caller signs out afterwards.
  Future<void> deleteAccount();
}

class FirebaseAccountRepository implements AccountRepository {
  FirebaseAccountRepository(this._api);

  final Api _api;

  @override
  Future<void> deleteAccount() => _api.call('deleteMyAccount');
}

class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository(this._db, this._uid);

  final FakeBackend _db;
  final String Function() _uid;

  @override
  Future<void> deleteAccount() => _db.deleteAccount(_uid());
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  ref.watch(sessionAccountProvider);
  return BackendConfig.isConfigured
      ? FirebaseAccountRepository(Api.instance)
      : FakeAccountRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/supabase/supabase_config.dart';

/// Account-wide actions (D2).
abstract interface class AccountRepository {
  /// Deletes the account and everything attached to it (Law 18-07). The
  /// caller signs out afterwards.
  Future<void> deleteAccount();
}

class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this._db);

  final sb.SupabaseClient _db;

  @override
  Future<void> deleteAccount() =>
      guardDb(() => _db.rpc<void>('delete_my_account'));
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
  return SupabaseConfig.isConfigured
      ? SupabaseAccountRepository(sb.Supabase.instance.client)
      : FakeAccountRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

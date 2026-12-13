import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/firebase/api.dart';
import '../../../core/firebase/backend_config.dart';
import '../domain/employer_profile.dart';

/// The signed-in employer's business profile (C1).
abstract interface class EmployerRepository {
  /// Null until the profile was saved once.
  Future<EmployerProfile?> mine();

  /// Creates or replaces the profile and the phone number.
  Future<void> save(EmployerProfile profile);
}

class FirebaseEmployerRepository implements EmployerRepository {
  FirebaseEmployerRepository(this._api);

  final Api _api;

  @override
  Future<EmployerProfile?> mine() async {
    final row = await _api.row('myEmployerProfile');
    return row == null ? null : EmployerProfile.fromRow(row);
  }

  @override
  Future<void> save(EmployerProfile p) => _api.call('saveEmployerProfile', {
    'profile': p.toRow(),
    'phone': p.phone,
  });
}

class FakeEmployerRepository implements EmployerRepository {
  FakeEmployerRepository(this._db, this._uid);

  final FakeBackend _db;
  final String Function() _uid;

  @override
  Future<EmployerProfile?> mine() => _db.employer(_uid());

  @override
  Future<void> save(EmployerProfile p) => _db.saveEmployer(_uid(), p);
}

final employerRepositoryProvider = Provider<EmployerRepository>((ref) {
  ref.watch(sessionAccountProvider);
  return BackendConfig.isConfigured
      ? FirebaseEmployerRepository(Api.instance)
      : FakeEmployerRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

/// The signed-in employer's saved profile (null before C1).
final myEmployerProfileProvider = FutureProvider<EmployerProfile?>(
  (ref) => ref.watch(employerRepositoryProvider).mine(),
);

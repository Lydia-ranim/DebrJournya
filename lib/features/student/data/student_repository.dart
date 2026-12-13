import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/firebase/api.dart';
import '../../../core/firebase/backend_config.dart';
import '../domain/student_profile.dart';

/// The signed-in student's profile (B1–B3, « Mes disponibilités »).
abstract interface class StudentRepository {
  /// Null until the profile was saved once.
  Future<StudentProfile?> mine();

  /// Creates or replaces the profile and the phone number.
  Future<void> save(StudentProfile profile);
}

class FirebaseStudentRepository implements StudentRepository {
  FirebaseStudentRepository(this._api);

  final Api _api;

  @override
  Future<StudentProfile?> mine() async {
    final row = await _api.row('myStudentProfile');
    return row == null ? null : StudentProfile.fromRow(row);
  }

  @override
  Future<void> save(StudentProfile p) =>
      _api.call('saveStudentProfile', {'profile': p.toRow(), 'phone': p.phone});
}

class FakeStudentRepository implements StudentRepository {
  FakeStudentRepository(this._db, this._uid);

  final FakeBackend _db;
  final String Function() _uid;

  @override
  Future<StudentProfile?> mine() => _db.student(_uid());

  @override
  Future<void> save(StudentProfile p) => _db.saveStudent(_uid(), p);
}

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  ref.watch(sessionAccountProvider);
  return BackendConfig.isConfigured
      ? FirebaseStudentRepository(Api.instance)
      : FakeStudentRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

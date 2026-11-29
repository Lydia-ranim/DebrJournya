import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/supabase/supabase_config.dart';
import '../domain/student_profile.dart';

/// The signed-in student's profile (B1–B3, « Mes disponibilités »).
abstract interface class StudentRepository {
  /// Null until the profile was saved once.
  Future<StudentProfile?> mine();

  /// Creates or replaces the profile and the phone number.
  Future<void> save(StudentProfile profile);
}

class SupabaseStudentRepository implements StudentRepository {
  SupabaseStudentRepository(this._db);

  final sb.SupabaseClient _db;

  String get _uid => _db.auth.currentUser!.id;

  @override
  Future<StudentProfile?> mine() => guardDb(() async {
    final row = await _db
        .from('student_profiles')
        .select('*, profiles(phone)')
        .eq('id', _uid)
        .maybeSingle();
    if (row == null) return null;
    final phone = (row['profiles'] as Map?)?['phone'] as String?;
    return StudentProfile.fromRow(row, phone: phone ?? '');
  });

  @override
  Future<void> save(StudentProfile p) => guardDb(() async {
    await _db.from('profiles').update({'phone': p.phone}).eq('id', _uid);
    // Update first: users may not write the id column (no upsert).
    final updated = await _db
        .from('student_profiles')
        .update(p.toRow())
        .eq('id', _uid)
        .select('id');
    if (updated.isEmpty) {
      await _db.from('student_profiles').insert({'id': _uid, ...p.toRow()});
    }
  });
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
  return SupabaseConfig.isConfigured
      ? SupabaseStudentRepository(sb.Supabase.instance.client)
      : FakeStudentRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

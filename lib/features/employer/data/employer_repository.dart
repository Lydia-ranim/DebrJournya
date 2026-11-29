import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/supabase/supabase_config.dart';
import '../domain/employer_profile.dart';

/// The signed-in employer's business profile (C1).
abstract interface class EmployerRepository {
  /// Null until the profile was saved once.
  Future<EmployerProfile?> mine();

  /// Creates or replaces the profile and the phone number.
  Future<void> save(EmployerProfile profile);
}

class SupabaseEmployerRepository implements EmployerRepository {
  SupabaseEmployerRepository(this._db);

  final sb.SupabaseClient _db;

  String get _uid => _db.auth.currentUser!.id;

  @override
  Future<EmployerProfile?> mine() => guardDb(() async {
    final row = await _db
        .from('employer_profiles')
        .select('*, profiles(phone)')
        .eq('id', _uid)
        .maybeSingle();
    if (row == null) return null;
    final phone = (row['profiles'] as Map?)?['phone'] as String?;
    return EmployerProfile.fromRow(row, phone: phone ?? '');
  });

  @override
  Future<void> save(EmployerProfile p) => guardDb(() async {
    await _db.from('profiles').update({'phone': p.phone}).eq('id', _uid);
    final updated = await _db
        .from('employer_profiles')
        .update(p.toRow())
        .eq('id', _uid)
        .select('id');
    if (updated.isEmpty) {
      await _db.from('employer_profiles').insert({'id': _uid, ...p.toRow()});
    }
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
  return SupabaseConfig.isConfigured
      ? SupabaseEmployerRepository(sb.Supabase.instance.client)
      : FakeEmployerRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

/// The signed-in employer's saved profile (null before C1).
final myEmployerProfileProvider = FutureProvider<EmployerProfile?>(
  (ref) => ref.watch(employerRepositoryProvider).mine(),
);

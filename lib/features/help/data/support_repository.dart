import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/supabase/supabase_config.dart';

/// What a D5 « Nous écrire » message is about (`support_messages.subject`).
enum SupportSubject { application, post, account, bug, other }

/// D5 « Nous écrire »: a message to the team (read in the dashboard). At
/// most 5 a day ([TooManyMessagesException]).
abstract interface class SupportRepository {
  Future<void> send(SupportSubject subject, String message);
}

class SupabaseSupportRepository implements SupportRepository {
  SupabaseSupportRepository(this._db);

  final sb.SupabaseClient _db;

  @override
  Future<void> send(SupportSubject subject, String message) => guardDb(
    () => _db.from('support_messages').insert({
      'user_id': _db.auth.currentUser?.id,
      'subject': subject.name,
      'message': message.trim(),
    }),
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
  return SupabaseConfig.isConfigured
      ? SupabaseSupportRepository(sb.Supabase.instance.client)
      : FakeSupportRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

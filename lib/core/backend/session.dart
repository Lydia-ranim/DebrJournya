import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';

/// Id of the signed-in user, for fake repositories (Supabase reads it from
/// the session itself).
String Function() currentUserId(Ref ref) => () {
  final id = ref.read(authRepositoryProvider).currentUser?.id;
  if (id == null) throw StateError('No signed-in user');
  return id;
};

/// The account whose data the app holds: the last one signed in. Account
/// repositories watch it, so signing in with another account loads every
/// list again and the next person on this phone never sees the previous
/// account's data. Signing out leaves it as is, so the screens closing
/// don't reload into errors.
final sessionAccountProvider = NotifierProvider<SessionAccount, String?>(
  SessionAccount.new,
);

class SessionAccount extends Notifier<String?> {
  @override
  String? build() {
    final auth = ref.watch(authRepositoryProvider);
    void sync() {
      final id = auth.currentUser?.id;
      if (id != null && id != state) state = id;
    }

    final subs = [
      auth.changes.listen((_) => sync()),
      auth.passwordRecovery.listen((_) => sync()),
    ];
    ref.onDispose(() {
      for (final s in subs) {
        s.cancel();
      }
    });
    return auth.currentUser?.id;
  }
}

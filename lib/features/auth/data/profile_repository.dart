import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/fake_store.dart';
import '../../../core/firebase/api.dart';
import '../../../core/firebase/backend_config.dart';
import 'auth_repository.dart';

/// What the user came for, chosen once on A6 (fixed for v1).
enum UserRole { student, employer }

/// The signed-in user's own profile (`profiles`).
abstract interface class ProfileRepository {
  /// The role, or null if A6 hasn't been answered yet.
  Future<UserRole?> myRole();

  Future<void> setRole(UserRole role);
}

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository(this._api);

  final Api _api;

  @override
  Future<UserRole?> myRole() async {
    final row = await _api.row('myProfile');
    final role = row?['role'] as String?;
    return role == null ? null : UserRole.values.byName(role);
  }

  @override
  Future<void> setRole(UserRole role) =>
      _api.call('setRole', {'role': role.name});
}

/// Roles kept per account, like the `profiles` table: a new account on the
/// same phone has no role until it answers A6. [role] is the role every
/// account starts with (tests); [userId] says who is signed in (one
/// account when null). With a [store], roles survive the app closing.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    UserRole? role,
    String? Function()? userId,
    FakeStore? store,
  }) : _initial = role,
       _userId = userId ?? (() => null),
       _store = store {
    try {
      final saved = store?.load() ?? const {};
      saved.forEach(
        (id, r) => _roles[id] = UserRole.values.byName(r as String),
      );
    } on Object {
      // Unreadable: no saved roles.
    }
  }

  final UserRole? _initial;
  final String? Function() _userId;
  final FakeStore? _store;
  final _roles = <String, UserRole>{};

  String get _me => _userId() ?? '';

  /// The signed-in account's role (for tests).
  UserRole? get role => _roles[_me] ?? _initial;

  @override
  Future<UserRole?> myRole() async => role;

  @override
  Future<void> setRole(UserRole r) async {
    if (role != null) return;
    _roles[_me] = r;
    _store?.save({for (final e in _roles.entries) e.key: e.value.name});
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => BackendConfig.isConfigured
      ? FirebaseProfileRepository(Api.instance)
      : FakeProfileRepository(
          userId: () => ref.read(authRepositoryProvider).currentUser?.id,
          store: fakeStoreOf(ref, 'roles'),
        ),
);

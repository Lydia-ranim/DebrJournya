import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_store.dart';
import '../domain/credentials.dart';
import '../../../core/supabase/supabase_config.dart';
import 'supabase_auth_repository.dart';

export '../../../core/backend/errors.dart' show NoConnectionException;

/// Wrong e-mail or password.
class InvalidCredentialsException implements Exception {
  const InvalidCredentialsException();
}

/// An account already exists with this e-mail.
class EmailTakenException implements Exception {
  const EmailTakenException();
}

/// The server refuses the e-mail address (it can't exist).
class InvalidEmailException implements Exception {
  const InvalidEmailException();
}

/// The password is refused by the server (too short or too common).
class WeakPasswordException implements Exception {
  const WeakPasswordException();
}

/// The account exists but its e-mail was never confirmed with the code.
class EmailNotConfirmedException implements Exception {
  const EmailNotConfirmedException();
}

/// The code typed doesn't match the one sent.
class InvalidCodeException implements Exception {
  const InvalidCodeException();
}

/// The code is too old; a new one must be requested.
class CodeExpiredException implements Exception {
  const CodeExpiredException();
}

/// Too many attempts or e-mails; wait before trying again.
class TooManyRequestsException implements Exception {
  const TooManyRequestsException();
}

/// Social sign-in providers.
enum SocialProvider { google, facebook }

/// Why a code was e-mailed: confirm a new account, reset a password, or
/// confirm the new address of an account ([AuthRepository.changeEmail]).
enum CodePurpose { signUp, recovery, emailChange }

/// Why a link (e-mail, Google) that came back to the app didn't sign in.
enum LinkProblem { expired, cancelled, failed }

/// The signed-in user, as far as the app needs to know.
class AuthUser {
  const AuthUser({required this.id, this.email, this.hasPassword = true});

  final String id;
  final String? email;

  /// Signs in with e-mail + password. False for Google / Facebook accounts:
  /// their address and password belong to the provider.
  final bool hasPassword;
}

/// E-mail + password accounts (e-mail confirmed with a code) and
/// Google / Facebook sign-in.
abstract interface class AuthRepository {
  AuthUser? get currentUser;

  /// Emits the user after sign-in / sign-out / session expiry, including a
  /// social sign-in finishing in the browser.
  Stream<AuthUser?> get changes;

  /// Fires when the user is signed in to reset their password (recovery
  /// code checked, or reset link opened): the app must ask for a new one.
  /// Those sign-ins are not on [changes].
  Stream<void> get passwordRecovery;

  /// Fires when a link opened the app but couldn't sign the user in.
  Stream<LinkProblem> get linkProblems;

  /// Creates the account. Returns the signed-in user when the server needs
  /// no confirmation (dashboard « Confirm email » off); null when it
  /// e-mailed a code to confirm the address first.
  Future<AuthUser?> signUp(String email, String password);

  Future<AuthUser> signIn(String email, String password);

  /// E-mails a new code ([CodePurpose.signUp] or [CodePurpose.recovery]).
  Future<void> sendCode(String email, CodePurpose purpose);

  /// Checks the code; signs the user in on success.
  Future<AuthUser> verifyCode(String email, String code, CodePurpose purpose);

  /// Sets a new password for the signed-in user (after a recovery code).
  Future<void> updatePassword(String password);

  /// Moves the signed-in account to [newEmail], once [password] proves it is
  /// its owner ([InvalidCredentialsException] if not). Returns true when the
  /// address changed at once (dashboard « Confirm email » off); false when a
  /// code was e-mailed to [newEmail] ([CodePurpose.emailChange]) and the
  /// change waits for it.
  Future<bool> changeEmail(String newEmail, String password);

  /// Replaces the password, once [current] is checked.
  Future<void> changePassword(String current, String next);

  /// Opens the provider's sign-in page; the result arrives on [changes].
  Future<void> signInWith(SocialProvider provider);

  Future<void> signOut();
}

/// In-memory accounts for tests and previews without Supabase.
/// Every code is [validCode]. [offline] simulates no network, [expired]
/// makes every code expired. [confirmEmail] mirrors the dashboard switch:
/// on (as on the live project since 2026-12-10, and in the preview) a code
/// confirms a new account or address; off (the tests' default) sign-up signs
/// in at once.
/// With a [store], accounts and the session survive the app closing.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.offline = false,
    this.expired = false,
    this.confirmEmail = false,
    String? validCode,
    this.delay = const Duration(milliseconds: 600),
    Map<String, String>? accounts,
    AuthUser? signedIn,
    this._store,
  }) : validCode = validCode ?? code,
       _user = signedIn,
       _passwords = {...?accounts},
       _confirmed = {...?accounts?.keys} {
    _restore();
  }

  /// The code that works unless a test sets another: 1234…
  static final code = '1234567890'.substring(0, Credentials.codeLength);

  bool offline;
  bool expired;
  final bool confirmEmail;
  final String validCode;
  final Duration delay;

  AuthUser? _user;
  final Map<String, String> _passwords;

  /// New address waiting for its code, per current address.
  final _pendingEmails = <String, String>{};

  /// Account ids of addresses that changed (the id stays, like Supabase's);
  /// the others are `fake-<address>`.
  final _ids = <String, String>{};

  String _idOf(String email) => _ids[email] ?? 'fake-$email';
  final Set<String> _confirmed;
  final FakeStore? _store;

  void _restore() {
    final saved = _store?.load();
    if (saved == null) return;
    try {
      _passwords.addAll(Map<String, String>.from(saved['passwords'] as Map));
      _confirmed.addAll(List<String>.from(saved['confirmed'] as List));
      if (saved['ids'] case final Map<String, dynamic> ids) {
        _ids.addAll(ids.cast<String, String>());
      }
      if (saved['user'] case {
        'id': final String id,
        'email': final String? e,
      }) {
        _user ??= AuthUser(id: id, email: e);
      }
    } on Object {
      // Unreadable: start without the saved accounts.
    }
  }

  void _save() => _store?.save({
    'passwords': _passwords,
    'confirmed': _confirmed.toList(),
    'ids': _ids,
    'user': _user == null ? null : {'id': _user!.id, 'email': _user!.email},
  });
  final _changes = StreamController<AuthUser?>.broadcast();
  final _recoveries = StreamController<void>.broadcast();

  /// (email, purpose) of every code sent, in order (for tests).
  final codesSent = <(String, CodePurpose)>[];

  /// Social providers opened, in order (for tests).
  final socialOpened = <SocialProvider>[];

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> get changes => _changes.stream;

  @override
  Stream<void> get passwordRecovery => _recoveries.stream;

  final _linkProblems = StreamController<LinkProblem>.broadcast();

  @override
  Stream<LinkProblem> get linkProblems => _linkProblems.stream;

  /// A link that doesn't work was opened (for tests).
  void failLink(LinkProblem problem) => _linkProblems.add(problem);

  /// The session ran out without a sign-out (for tests).
  void expireSession() {
    _user = null;
    _save();
    _changes.add(null);
  }

  Future<void> _step() async {
    await Future<void>.delayed(delay);
    if (offline) throw const NoConnectionException();
  }

  AuthUser _signInAs(String email, {bool recovery = false}) {
    final user = AuthUser(id: _idOf(email), email: email);
    _user = user;
    _save();
    recovery ? _recoveries.add(null) : _changes.add(user);
    return user;
  }

  @override
  Future<AuthUser?> signUp(String email, String password) async {
    await _step();
    if (_confirmed.contains(email)) throw const EmailTakenException();
    if (password.length < 8) throw const WeakPasswordException();
    _passwords[email] = password;
    _save();
    if (!confirmEmail) {
      _confirmed.add(email);
      return _signInAs(email);
    }
    codesSent.add((email, CodePurpose.signUp));
    return null;
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    await _step();
    if (_passwords[email] != password) {
      throw const InvalidCredentialsException();
    }
    if (!_confirmed.contains(email)) throw const EmailNotConfirmedException();
    return _signInAs(email);
  }

  @override
  Future<void> sendCode(String email, CodePurpose purpose) async {
    await _step();
    codesSent.add((email, purpose));
  }

  @override
  Future<AuthUser> verifyCode(
    String email,
    String code,
    CodePurpose purpose,
  ) async {
    await _step();
    if (expired) throw const CodeExpiredException();
    if (code != validCode) throw const InvalidCodeException();
    if (purpose == CodePurpose.emailChange) {
      final from = _pendingEmails.entries
          .firstWhere(
            (e) => e.value == email,
            orElse: () => throw const InvalidCodeException(),
          )
          .key;
      _pendingEmails.remove(from);
      return _moveTo(from, email);
    }
    _confirmed.add(email);
    return _signInAs(email, recovery: purpose == CodePurpose.recovery);
  }

  @override
  Future<void> updatePassword(String password) async {
    await _step();
    if (password.length < 8) throw const WeakPasswordException();
    final email = _user?.email;
    if (email != null) _passwords[email] = password;
    _save();
  }

  @override
  Future<bool> changeEmail(String newEmail, String password) async {
    await _step();
    final from = _user?.email;
    if (from == null || _passwords[from] != password) {
      throw const InvalidCredentialsException();
    }
    if (_passwords.containsKey(newEmail)) throw const EmailTakenException();
    if (!confirmEmail) {
      _moveTo(from, newEmail);
      return true;
    }
    _pendingEmails[from] = newEmail;
    codesSent.add((newEmail, CodePurpose.emailChange));
    return false;
  }

  AuthUser _moveTo(String from, String to) {
    final password = _passwords.remove(from);
    if (password != null) _passwords[to] = password;
    _confirmed
      ..remove(from)
      ..add(to);
    _ids
      ..remove(from)
      ..[to] = _user!.id;
    final user = AuthUser(id: _user!.id, email: to);
    _user = user;
    _save();
    _changes.add(user);
    return user;
  }

  @override
  Future<void> changePassword(String current, String next) async {
    await _step();
    final email = _user?.email;
    if (email == null || _passwords[email] != current) {
      throw const InvalidCredentialsException();
    }
    if (next.length < 8) throw const WeakPasswordException();
    _passwords[email] = next;
    _save();
  }

  @override
  Future<void> signInWith(SocialProvider provider) async {
    await _step();
    socialOpened.add(provider);
  }

  /// Like Supabase: the session on the phone goes first, then the server
  /// is told (which fails offline).
  @override
  Future<void> signOut() async {
    _user = null;
    _save();
    _changes.add(null);
    if (offline) throw const NoConnectionException();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseConfig.isConfigured
      ? SupabaseAuthRepository.fromInstance()
      // Like the live project: a code confirms every new address.
      : FakeAuthRepository(store: fakeStoreOf(ref, 'auth'), confirmEmail: true),
);

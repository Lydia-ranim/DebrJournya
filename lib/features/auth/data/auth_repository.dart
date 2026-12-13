import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_store.dart';
import '../../../core/firebase/backend_config.dart';
import '../../../core/l10n/locale_provider.dart';
import 'firebase_auth_repository.dart';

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

/// The account exists but its e-mail was never confirmed (link not opened).
class EmailNotConfirmedException implements Exception {
  const EmailNotConfirmedException();
}

/// « J'ai confirmé » but the link wasn't opened yet.
class NotConfirmedYetException implements Exception {
  const NotConfirmedYetException();
}

/// Too many attempts or e-mails; wait before trying again.
class TooManyRequestsException implements Exception {
  const TooManyRequestsException();
}

/// Social sign-in providers.
enum SocialProvider { google, facebook }

/// Why a link was e-mailed: confirm a new account, reset a password, or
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

/// E-mail + password accounts (the address confirmed by an e-mailed link)
/// and Google / Facebook sign-in (hidden for now).
abstract interface class AuthRepository {
  /// The signed-in user, once their address is confirmed.
  AuthUser? get currentUser;

  /// Emits the user after sign-in / sign-out / session expiry, and when a
  /// new account's address is confirmed.
  Stream<AuthUser?> get changes;

  /// Fires when a link opened the app but couldn't sign the user in.
  Stream<LinkProblem> get linkProblems;

  /// Creates the account. Returns the signed-in user when the server needs
  /// no confirmation; null when it e-mailed a link to confirm the address
  /// first (A5).
  Future<AuthUser?> signUp(String email, String password);

  /// [EmailNotConfirmedException] when the link was never opened.
  Future<AuthUser> signIn(String email, String password);

  /// E-mails the link again ([CodePurpose.signUp]), a password reset link
  /// ([CodePurpose.recovery]), or the new address's link again
  /// ([CodePurpose.emailChange]).
  Future<void> sendCode(String email, CodePurpose purpose);

  /// A5 « J'ai confirmé »: signs the user in once the link e-mailed to
  /// [email] was opened; [NotConfirmedYetException] otherwise.
  Future<AuthUser> checkConfirmed(String email);

  /// Moves the signed-in account to [newEmail], once [password] proves it is
  /// its owner ([InvalidCredentialsException] if not). Returns true when the
  /// address changed at once; false when a link was e-mailed to [newEmail]
  /// and the change waits for it.
  Future<bool> changeEmail(String newEmail, String password);

  /// Replaces the password, once [current] is checked.
  Future<void> changePassword(String current, String next);

  /// Opens the provider's sign-in page; the result arrives on [changes].
  Future<void> signInWith(SocialProvider provider);

  Future<void> signOut();
}

/// In-memory accounts for tests and previews without Firebase.
/// [offline] simulates no network. [confirmEmail]: on (as with Firebase, and
/// in the preview) a link confirms a new account or address; off (the tests'
/// default) sign-up signs in at once. [autoConfirm]: « J'ai confirmé » works
/// as if the link was opened (the preview: no e-mail is sent); off, a test
/// opens it with [openLink]. [accounts] are confirmed (address → password);
/// [unconfirmed] ones wait for their link.
/// With a [store], accounts and the session survive the app closing.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.offline = false,
    this.confirmEmail = false,
    this.autoConfirm = true,
    this.delay = const Duration(milliseconds: 600),
    Map<String, String>? accounts,
    Map<String, String>? unconfirmed,
    AuthUser? signedIn,
    this._store,
  }) : _user = signedIn,
       _passwords = {...?accounts, ...?unconfirmed},
       _confirmed = {...?accounts?.keys} {
    _restore();
  }

  bool offline;
  final bool confirmEmail;
  bool autoConfirm;
  final Duration delay;

  AuthUser? _user;
  final Map<String, String> _passwords;

  /// New address waiting for its link, per current address.
  final _pendingEmails = <String, String>{};

  /// Addresses whose link was opened.
  final _opened = <String>{};

  /// Account ids of addresses that changed (the id stays); the others are
  /// `fake-<address>`.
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

  /// (email, purpose) of every link e-mailed, in order (for tests).
  final linksSent = <(String, CodePurpose)>[];

  /// Social providers opened, in order (for tests).
  final socialOpened = <SocialProvider>[];

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> get changes => _changes.stream;

  final _linkProblems = StreamController<LinkProblem>.broadcast();

  @override
  Stream<LinkProblem> get linkProblems => _linkProblems.stream;

  /// A link that doesn't work was opened (for tests).
  void failLink(LinkProblem problem) => _linkProblems.add(problem);

  /// The link e-mailed to [email] is opened (for tests): a new account is
  /// confirmed, a new address replaces the old one.
  void openLink(String email) {
    _opened.add(email);
    final from = _pendingEmails.entries
        .where((e) => e.value == email)
        .map((e) => e.key)
        .firstOrNull;
    if (from != null) {
      _pendingEmails.remove(from);
      _moveTo(from, email);
    }
  }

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

  AuthUser _signInAs(String email) {
    final user = AuthUser(id: _idOf(email), email: email);
    _user = user;
    _save();
    _changes.add(user);
    return user;
  }

  @override
  Future<AuthUser?> signUp(String email, String password) async {
    await _step();
    if (_passwords.containsKey(email)) throw const EmailTakenException();
    if (password.length < 8) throw const WeakPasswordException();
    _passwords[email] = password;
    _save();
    if (!confirmEmail) {
      _confirmed.add(email);
      return _signInAs(email);
    }
    linksSent.add((email, CodePurpose.signUp));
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
    linksSent.add((email, purpose));
  }

  @override
  Future<AuthUser> checkConfirmed(String email) async {
    await _step();
    final opened = autoConfirm || _opened.contains(email);
    if (!_passwords.containsKey(email) || !opened) {
      throw const NotConfirmedYetException();
    }
    _confirmed.add(email);
    return _signInAs(email);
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
    linksSent.add((newEmail, CodePurpose.emailChange));
    return false;
  }

  AuthUser _moveTo(String from, String to) {
    final password = _passwords.remove(from);
    if (password != null) _passwords[to] = password;
    _confirmed
      ..remove(from)
      ..add(to);
    final id = _user?.id ?? _idOf(from);
    _ids
      ..remove(from)
      ..[to] = id;
    final user = AuthUser(id: id, email: to);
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

  /// The session on the phone goes first, then the server is told (which
  /// fails offline).
  @override
  Future<void> signOut() async {
    _user = null;
    _save();
    _changes.add(null);
    if (offline) throw const NoConnectionException();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => BackendConfig.isConfigured
      ? FirebaseAuthRepository.fromInstance(
          language: () => ref.read(localeProvider)?.languageCode ?? 'fr',
        )
      // Like Firebase: a link confirms every new address.
      : FakeAuthRepository(store: fakeStoreOf(ref, 'auth'), confirmEmail: true),
);

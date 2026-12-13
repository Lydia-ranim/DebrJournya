import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;

import 'auth_repository.dart';

/// Accounts through Firebase Auth: e-mail + password, the address confirmed
/// by a link Firebase e-mails itself (no SMTP to run). Until the link is
/// opened the account exists but the app treats it as signed out
/// ([currentUser] is null) and the server refuses its calls.
/// [language] gives the app's language (`fr` / `ar`): the e-mails are
/// written in it.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, {required this.language});

  factory FirebaseAuthRepository.fromInstance({
    required String Function() language,
  }) => FirebaseAuthRepository(fb.FirebaseAuth.instance, language: language);

  final fb.FirebaseAuth _auth;
  final String Function() language;

  static bool _isPasswordAccount(fb.User u) =>
      u.providerData.any((p) => p.providerId == 'password');

  /// The user the app sees: confirmed (or signed in with a provider that
  /// vouches for the address, such as Google).
  static AuthUser? _map(fb.User? u) {
    if (u == null) return null;
    final password = _isPasswordAccount(u);
    if (password && !u.emailVerified) return null;
    return AuthUser(id: u.uid, email: u.email, hasPassword: password);
  }

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  /// `userChanges` also fires after a reload, when the link was opened.
  @override
  Stream<AuthUser?> get changes => _auth
      .userChanges()
      .map(_map)
      .distinct((a, b) => a?.id == b?.id && a?.email == b?.email);

  /// No deep link comes back to the app with Firebase (the e-mailed links
  /// open Firebase's own page).
  @override
  Stream<LinkProblem> get linkProblems => const Stream.empty();

  Future<void> _speak() => _auth.setLanguageCode(language());

  @override
  Future<AuthUser?> signUp(String email, String password) => _guard(() async {
    final res = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _speak();
    await res.user!.sendEmailVerification();
    return null;
  });

  @override
  Future<AuthUser> signIn(String email, String password) => _guard(() async {
    final res = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = _map(res.user);
    if (user == null) throw const EmailNotConfirmedException();
    return user;
  });

  @override
  Future<void> sendCode(String email, CodePurpose purpose) => _guard(() async {
    await _speak();
    switch (purpose) {
      case CodePurpose.signUp:
        final u = _auth.currentUser;
        if (u == null || u.email != email) {
          throw const NotConfirmedYetException();
        }
        await u.sendEmailVerification();
      case CodePurpose.recovery:
        await _auth.sendPasswordResetEmail(email: email);
      case CodePurpose.emailChange:
        await _auth.currentUser!.verifyBeforeUpdateEmail(email);
    }
  });

  @override
  Future<AuthUser> checkConfirmed(String email) => _guard(() async {
    final u = _auth.currentUser;
    if (u == null) throw const NotConfirmedYetException();
    await u.reload();
    final fresh = _auth.currentUser;
    if (fresh == null || !fresh.emailVerified) {
      throw const NotConfirmedYetException();
    }
    // The server reads `email_verified` from the token: get a new one.
    await fresh.getIdToken(true);
    return _map(fresh)!;
  });

  /// Firebase asks for a recent sign-in before these changes: signing in
  /// again with the password is also the check that it is the owner.
  Future<fb.User> _reauthenticate(String password) async {
    final u = _auth.currentUser;
    final email = u?.email;
    if (u == null || email == null) throw const InvalidCredentialsException();
    await u.reauthenticateWithCredential(
      fb.EmailAuthProvider.credential(email: email, password: password),
    );
    return u;
  }

  /// A link goes to the new address; the address changes once it is opened
  /// (the session then ends and the user signs in with the new one).
  @override
  Future<bool> changeEmail(String newEmail, String password) =>
      _guard(() async {
        final u = await _reauthenticate(password);
        await _speak();
        await u.verifyBeforeUpdateEmail(newEmail);
        return false;
      });

  @override
  Future<void> changePassword(String current, String next) => _guard(() async {
    final u = await _reauthenticate(current);
    await u.updatePassword(next);
  });

  /// Google / Facebook are hidden (`Features`) until they are built with
  /// Firebase (google_sign_in).
  @override
  Future<void> signInWith(SocialProvider provider) =>
      throw UnsupportedError('Social sign-in is not built on Firebase yet');

  @override
  Future<void> signOut() => _auth.signOut();

  /// Turns Firebase errors into the app's exceptions.
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on fb.FirebaseAuthException catch (e) {
      throw authError(e);
    }
  }

  /// The app exception for a Firebase Auth error code.
  static Object authError(fb.FirebaseAuthException e) => switch (e.code) {
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'wrong-password' ||
    'user-not-found' ||
    'user-mismatch' => const InvalidCredentialsException(),
    'email-already-in-use' => const EmailTakenException(),
    'invalid-email' || 'invalid-new-email' => const InvalidEmailException(),
    'weak-password' => const WeakPasswordException(),
    'too-many-requests' => const TooManyRequestsException(),
    'network-request-failed' => const NoConnectionException(),
    _ => e,
  };
}

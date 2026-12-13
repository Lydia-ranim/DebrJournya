import 'dart:async';

import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/data/firebase_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';

/// What the app asks of Firebase Auth to create, confirm and change an
/// account (the e-mailed links replace the former codes).
void main() {
  const email = 'amina@exemple.com';

  late _Auth auth;
  late FirebaseAuthRepository repo;

  setUp(() {
    auth = _Auth();
    repo = FirebaseAuthRepository(auth, language: () => 'ar');
  });

  test(
    'sign-up e-mails a link in the app language; not signed in yet',
    () async {
      expect(await repo.signUp(email, 'motdepasse1'), isNull);
      expect(auth.user!.verificationsSent, 1);
      expect(auth.spoken, 'ar');
      expect(repo.currentUser, isNull);
    },
  );

  test('« J’ai confirmé » before the link is opened: not yet', () async {
    await repo.signUp(email, 'motdepasse1');
    expect(
      repo.checkConfirmed(email),
      throwsA(isA<NotConfirmedYetException>()),
    );
  });

  test('once the link is opened: signed in, with a fresh token', () async {
    await repo.signUp(email, 'motdepasse1');
    auth.user!.verifiedOnServer = true;
    final user = await repo.checkConfirmed(email);
    expect(user.email, email);
    expect(user.hasPassword, isTrue);
    expect(auth.user!.tokenRefreshed, isTrue);
    expect(repo.currentUser?.id, auth.user!.uid);
  });

  test(
    'signing in with an address never confirmed asks for the link',
    () async {
      await repo.signUp(email, 'motdepasse1');
      expect(
        repo.signIn(email, 'motdepasse1'),
        throwsA(isA<EmailNotConfirmedException>()),
      );
      await repo.sendCode(email, CodePurpose.signUp);
      expect(auth.user!.verificationsSent, 2);
    },
  );

  test('forgotten password: Firebase e-mails its reset link', () async {
    await repo.sendCode(email, CodePurpose.recovery);
    expect(auth.resetsSent, [email]);
  });

  test('new address: password checked again, then a link to it', () async {
    auth.user = _User(email, verified: true);
    expect(await repo.changeEmail('neuf@exemple.com', 'motdepasse1'), isFalse);
    expect(auth.user!.reauthenticatedWith, 'motdepasse1');
    expect(auth.user!.newEmailLink, 'neuf@exemple.com');
  });

  test('Firebase errors become the app’s exceptions', () {
    Object map(String code) =>
        FirebaseAuthRepository.authError(fb.FirebaseAuthException(code: code));
    expect(map('invalid-credential'), isA<InvalidCredentialsException>());
    expect(map('wrong-password'), isA<InvalidCredentialsException>());
    expect(map('email-already-in-use'), isA<EmailTakenException>());
    expect(map('invalid-email'), isA<InvalidEmailException>());
    expect(map('weak-password'), isA<WeakPasswordException>());
    expect(map('too-many-requests'), isA<TooManyRequestsException>());
    expect(map('network-request-failed'), isA<NoConnectionException>());
    expect(map('operation-not-allowed'), isA<fb.FirebaseAuthException>());
  });

  test('a wrong password on sign-in is « invalid credentials »', () async {
    auth.user = _User(email, verified: true);
    auth.failWith = 'invalid-credential';
    expect(
      repo.signIn(email, 'faux'),
      throwsA(isA<InvalidCredentialsException>()),
    );
  });
}

class _Auth extends Fake implements fb.FirebaseAuth {
  _User? user;
  String? spoken;
  String? failWith;
  final resetsSent = <String>[];
  final _changes = StreamController<fb.User?>.broadcast();

  @override
  fb.User? get currentUser => user;

  @override
  Stream<fb.User?> userChanges() => _changes.stream;

  @override
  Future<void> setLanguageCode(String? code) async => spoken = code;

  @override
  Future<fb.UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    user = _User(email);
    return _Credential(user!);
  }

  @override
  Future<fb.UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (failWith case final code?) throw fb.FirebaseAuthException(code: code);
    user ??= _User(email);
    return _Credential(user!);
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    fb.ActionCodeSettings? actionCodeSettings,
  }) async => resetsSent.add(email);
}

class _Credential extends Fake implements fb.UserCredential {
  _Credential(this.user);

  @override
  final fb.User user;
}

class _Info extends Fake implements fb.UserInfo {
  @override
  String get providerId => 'password';
}

class _User extends Fake implements fb.User {
  _User(this.email, {bool verified = false})
    : verifiedOnServer = verified,
      _verified = verified;

  @override
  final String email;

  bool verifiedOnServer;
  bool _verified;
  int verificationsSent = 0;
  bool tokenRefreshed = false;
  String? reauthenticatedWith;
  String? newEmailLink;

  @override
  String get uid => 'uid-$email';

  @override
  bool get emailVerified => _verified;

  @override
  List<fb.UserInfo> get providerData => [_Info()];

  @override
  Future<void> sendEmailVerification([fb.ActionCodeSettings? s]) async =>
      verificationsSent++;

  @override
  Future<void> reload() async => _verified = verifiedOnServer;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    tokenRefreshed = forceRefresh;
    return 'token';
  }

  @override
  Future<fb.UserCredential> reauthenticateWithCredential(
    fb.AuthCredential credential,
  ) async {
    reauthenticatedWith = (credential as fb.EmailAuthCredential).password;
    return _Credential(this);
  }

  @override
  Future<void> verifyBeforeUpdateEmail(
    String newEmail, [
    fb.ActionCodeSettings? s,
  ]) async => newEmailLink = newEmail;
}

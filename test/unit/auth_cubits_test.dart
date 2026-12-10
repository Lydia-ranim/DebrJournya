import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/logic/auth_cubits.dart';
import 'package:flutter_test/flutter_test.dart';

const _email = 'lina@univ.dz';
const _password = 'motdepasse1';

FakeAuthRepository _auth({
  bool offline = false,
  bool confirmEmail = false,
  Map<String, String>? accounts,
}) => FakeAuthRepository(
  delay: Duration.zero,
  offline: offline,
  confirmEmail: confirmEmail,
  accounts: accounts,
);

T _open<T extends AuthFormCubit>(T cubit) {
  addTearDown(cubit.close);
  return cubit;
}

void main() {
  group('SignInCubit', () {
    test('a malformed e-mail is refused before asking the server', () async {
      final auth = _auth(accounts: {_email: _password});
      final cubit = _open(SignInCubit(auth));
      await cubit.submit('lina@', _password);
      expect(cubit.state.emailError, AuthProblem.invalidEmail);
      expect(cubit.state.busy, isFalse);
      expect(auth.currentUser, isNull);
    });

    test('an empty password reads as wrong credentials', () async {
      final cubit = _open(SignInCubit(_auth()));
      await cubit.submit(_email, '');
      expect(cubit.state.passwordError, AuthProblem.wrongCredentials);
    });

    test('a wrong password shows under the password field', () async {
      final cubit = _open(SignInCubit(_auth(accounts: {_email: _password})));
      await cubit.submit(_email, 'autre-chose');
      expect(cubit.state.passwordError, AuthProblem.wrongCredentials);
      expect(cubit.state.busy, isFalse);
    });

    test('the right password signs in, the loader on meanwhile', () async {
      final auth = _auth(accounts: {_email: _password});
      final cubit = _open(SignInCubit(auth));
      final busy = cubit.stream.map((s) => s.busy).toList();
      await cubit.submit(' Lina@Univ.dz ', _password);
      await cubit.close();
      expect(await busy, [true, false]);
      expect(auth.currentUser?.email, _email);
      expect(cubit.state.codeSentTo, isNull);
    });

    test('an address never confirmed gets a new code', () async {
      final auth = _auth(confirmEmail: true);
      await auth.signUp(_email, _password);
      final cubit = _open(SignInCubit(auth));
      await cubit.submit(_email, _password);
      expect(cubit.state.codeSentTo, _email);
      expect(auth.codesSent.last, (_email, CodePurpose.signUp));
    });

    test('no network: counted for the banner, no message', () async {
      final cubit = _open(SignInCubit(_auth(offline: true)));
      await cubit.submit(_email, _password);
      expect(cubit.state.offline, 1);
      expect(cubit.state.notice, isNull);
      await cubit.submit(_email, _password);
      expect(cubit.state.offline, 2);
    });

    test('typing clears the errors', () async {
      final cubit = _open(SignInCubit(_auth()));
      await cubit.submit('x', '');
      cubit.edited();
      expect(cubit.state.emailError, isNull);
      expect(cubit.state.passwordError, isNull);
    });

    test('Google: opened; offline: banner', () async {
      final auth = _auth();
      await _open(SignInCubit(auth)).social(SocialProvider.google);
      expect(auth.socialOpened, [SocialProvider.google]);
      final offline = _open(SignInCubit(_auth(offline: true)));
      await offline.social(SocialProvider.google);
      expect(offline.state.offline, 1);
    });

    test('closing the screen mid-request is harmless', () async {
      final cubit = SignInCubit(_auth(accounts: {_email: _password}));
      final pending = cubit.submit(_email, _password);
      await cubit.close();
      await expectLater(pending, completes);
    });
  });

  group('SignUpCubit', () {
    test('ready only with both fields typed and the terms accepted', () {
      final cubit = _open(SignUpCubit(_auth()));
      cubit.fieldsChanged(_email, _password);
      expect(cubit.state.ready, isFalse);
      cubit.accept(true);
      expect(cubit.state.ready, isTrue);
      cubit.fieldsChanged(_email, '');
      expect(cubit.state.ready, isFalse);
    });

    test('both problems are shown at once', () async {
      final auth = _auth();
      final cubit = _open(SignUpCubit(auth));
      await cubit.submit('lina', 'court');
      expect(cubit.state.emailError, AuthProblem.invalidEmail);
      expect(cubit.state.passwordError, AuthProblem.passwordTooShort);
      expect(auth.currentUser, isNull);
    });

    test('an address already used', () async {
      final cubit = _open(SignUpCubit(_auth(accounts: {_email: _password})));
      await cubit.submit(_email, _password);
      expect(cubit.state.emailError, AuthProblem.emailTaken);
    });

    test('« Confirm email » off: signed in at once, no code', () async {
      final auth = _auth();
      final cubit = _open(SignUpCubit(auth));
      await cubit.submit(_email, _password);
      expect(auth.currentUser?.email, _email);
      expect(cubit.state.codeSentTo, isNull);
    });

    test('« Confirm email » on: a code is sent', () async {
      final cubit = _open(SignUpCubit(_auth(confirmEmail: true)));
      await cubit.submit(_email, _password);
      expect(cubit.state.codeSentTo, _email);
    });
  });

  group('ForgotPasswordCubit', () {
    test('sends a recovery code to a valid address only', () async {
      final auth = _auth();
      final cubit = _open(ForgotPasswordCubit(auth));
      await cubit.submit('pas-un-email');
      expect(cubit.state.emailError, AuthProblem.invalidEmail);
      expect(auth.codesSent, isEmpty);
      await cubit.submit(_email);
      expect(cubit.state.codeSentTo, _email);
      expect(auth.codesSent, [(_email, CodePurpose.recovery)]);
    });

    test(
      'sending again to the same address opens the code screen again',
      () async {
        final cubit = _open(ForgotPasswordCubit(_auth()));
        final sent = cubit.stream.map((s) => s.codeSentTo).toList();
        await cubit.submit(_email);
        await cubit.submit(_email);
        await cubit.close();
        // Each send goes back to null first, so the screen sees a new change.
        final values = await sent;
        var opened = 0;
        for (var i = 0; i < values.length; i++) {
          if (values[i] == _email && (i == 0 || values[i - 1] != _email)) {
            opened++;
          }
        }
        expect(opened, 2);
      },
    );
  });

  group('NewPasswordCubit', () {
    test('too short, then saved', () async {
      final cubit = _open(NewPasswordCubit(_auth()));
      await cubit.submit('court');
      expect(cubit.state.passwordError, AuthProblem.passwordTooShort);
      expect(cubit.state.done, isFalse);
      await cubit.submit(_password);
      expect(cubit.state.done, isTrue);
      expect(cubit.state.passwordError, isNull);
    });
  });

  group('ChangeEmailCubit / ChangePasswordCubit', () {
    FakeAuthRepository signedIn({bool confirmEmail = false}) =>
        FakeAuthRepository(
          delay: Duration.zero,
          confirmEmail: confirmEmail,
          accounts: {_email: _password, 'pris@univ.dz': 'autre-mdp'},
          signedIn: const AuthUser(id: 'fake-lina', email: _email),
        );

    test('e-mail: checked before asking the server', () async {
      final cubit = _open(ChangeEmailCubit(signedIn()));
      await cubit.submit('lina', '');
      expect(cubit.state.emailError, AuthProblem.invalidEmail);
      expect(cubit.state.passwordError, AuthProblem.wrongPassword);
      await cubit.submit(' LINA@univ.dz', _password);
      expect(cubit.state.emailError, AuthProblem.sameEmail);
    });

    test('e-mail: wrong password, address taken', () async {
      final cubit = _open(ChangeEmailCubit(signedIn()));
      await cubit.submit('nouvelle@univ.dz', 'faux');
      expect(cubit.state.passwordError, AuthProblem.wrongPassword);
      await cubit.submit('pris@univ.dz', _password);
      expect(cubit.state.emailError, AuthProblem.emailTaken);
    });

    test('e-mail: at once, or a code when « Confirm email » is on', () async {
      final now = signedIn();
      final cubit = _open(ChangeEmailCubit(now));
      await cubit.submit('nouvelle@univ.dz', _password);
      expect(cubit.state.done, isTrue);
      expect(now.currentUser?.email, 'nouvelle@univ.dz');

      final later = signedIn(confirmEmail: true);
      final withCode = _open(ChangeEmailCubit(later));
      await withCode.submit('nouvelle@univ.dz', _password);
      expect(withCode.state.codeSentTo, 'nouvelle@univ.dz');
      expect(later.currentUser?.email, _email);
      await later.verifyCode(
        'nouvelle@univ.dz',
        FakeAuthRepository.code,
        CodePurpose.emailChange,
      );
      expect(later.currentUser?.email, 'nouvelle@univ.dz');
      expect(later.currentUser?.id, 'fake-lina', reason: 'same account');
    });

    test('password: current one checked, new one long enough', () async {
      final auth = signedIn();
      final cubit = _open(ChangePasswordCubit(auth));
      await cubit.submit('', 'court');
      expect(cubit.state.passwordError, AuthProblem.wrongPassword);
      expect(cubit.state.newPasswordError, AuthProblem.passwordTooShort);
      await cubit.submit('faux', 'nouveau-mdp');
      expect(cubit.state.passwordError, AuthProblem.wrongPassword);
      await cubit.submit(_password, 'nouveau-mdp');
      expect(cubit.state.done, isTrue);
      await auth.signOut();
      expect((await auth.signIn(_email, 'nouveau-mdp')).email, _email);
    });
  });
}

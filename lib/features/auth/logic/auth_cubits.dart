import '../data/auth_repository.dart';
import '../domain/credentials.dart';
import 'auth_form_cubit.dart';

export 'auth_form_cubit.dart';

/// Connexion. A successful sign-in changes nothing here: the router sees
/// the new session and moves on. An address never confirmed gets a new
/// code ([AuthFormState.codeSentTo]).
class SignInCubit extends AuthFormCubit {
  SignInCubit(super.auth);

  Future<void> submit(String rawEmail, String password) async {
    final email = Credentials.normalizeEmail(rawEmail);
    if (!Credentials.isEmail(email)) {
      return put(state.cleared.copyWith(emailError: AuthProblem.invalidEmail));
    }
    if (password.isEmpty) {
      return put(
        state.cleared.copyWith(passwordError: AuthProblem.wrongCredentials),
      );
    }
    await submitting(
      () async {
        try {
          await auth.signIn(email, password);
        } on EmailNotConfirmedException {
          await auth.sendCode(email, CodePurpose.signUp);
          put(state.copyWith(codeSentTo: email));
        }
      },
      known: (e) => switch (e) {
        InvalidCredentialsException() => state.copyWith(
          passwordError: AuthProblem.wrongCredentials,
        ),
        _ => null,
      },
    );
  }
}

/// Inscription: signed in at once (the router moves on), or a code is
/// e-mailed when the server wants the address confirmed.
class SignUpCubit extends AuthFormCubit {
  SignUpCubit(super.auth);

  void fieldsChanged(String email, String password) => put(
    state.cleared.copyWith(filled: email.isNotEmpty && password.isNotEmpty),
  );

  void accept(bool accepted) => put(state.copyWith(accepted: accepted));

  Future<void> submit(String rawEmail, String password) async {
    final email = Credentials.normalizeEmail(rawEmail);
    final badEmail = !Credentials.isEmail(email);
    final badPassword = !Credentials.isStrongEnough(password);
    if (badEmail || badPassword) {
      return put(
        state.cleared.copyWith(
          emailError: badEmail ? AuthProblem.invalidEmail : null,
          passwordError: badPassword ? AuthProblem.passwordTooShort : null,
        ),
      );
    }
    await submitting(
      () async {
        final user = await auth.signUp(email, password);
        if (user == null) put(state.copyWith(codeSentTo: email));
      },
      known: (e) => switch (e) {
        EmailTakenException() => state.copyWith(
          emailError: AuthProblem.emailTaken,
        ),
        InvalidEmailException() => state.copyWith(
          emailError: AuthProblem.invalidEmail,
        ),
        WeakPasswordException() => state.copyWith(
          passwordError: AuthProblem.passwordTooShort,
        ),
        _ => null,
      },
    );
  }
}

/// Mot de passe oublié: e-mails a recovery code.
class ForgotPasswordCubit extends AuthFormCubit {
  ForgotPasswordCubit(super.auth);

  Future<void> submit(String rawEmail) async {
    final email = Credentials.normalizeEmail(rawEmail);
    if (!Credentials.isEmail(email)) {
      return put(state.cleared.copyWith(emailError: AuthProblem.invalidEmail));
    }
    await submitting(
      () async {
        await auth.sendCode(email, CodePurpose.recovery);
        put(state.copyWith(codeSentTo: email));
      },
      known: (e) => switch (e) {
        InvalidEmailException() => state.copyWith(
          emailError: AuthProblem.invalidEmail,
        ),
        _ => null,
      },
    );
  }
}

/// Nouveau mot de passe, after a recovery code signed the user in.
class NewPasswordCubit extends AuthFormCubit {
  NewPasswordCubit(super.auth);

  Future<void> submit(String password) async {
    if (!Credentials.isStrongEnough(password)) {
      return put(
        state.cleared.copyWith(passwordError: AuthProblem.passwordTooShort),
      );
    }
    await submitting(
      () async {
        await auth.updatePassword(password);
        put(state.copyWith(done: true));
      },
      known: (e) => switch (e) {
        WeakPasswordException() => state.copyWith(
          passwordError: AuthProblem.passwordTooShort,
        ),
        _ => null,
      },
    );
  }
}

/// Réglages · « Changer d’e-mail »: the new address and the current
/// password. Changed at once ([AuthFormState.done]) or a code goes to the new
/// address ([AuthFormState.codeSentTo]).
class ChangeEmailCubit extends AuthFormCubit {
  ChangeEmailCubit(super.auth);

  Future<void> submit(String rawEmail, String password) async {
    final email = Credentials.normalizeEmail(rawEmail);
    final current = auth.currentUser?.email;
    final AuthProblem? emailProblem = !Credentials.isEmail(email)
        ? AuthProblem.invalidEmail
        : email == current
        ? AuthProblem.sameEmail
        : null;
    if (emailProblem != null || password.isEmpty) {
      return put(
        state.cleared.copyWith(
          emailError: emailProblem,
          passwordError: password.isEmpty ? AuthProblem.wrongPassword : null,
        ),
      );
    }
    await submitting(
      () async {
        final changed = await auth.changeEmail(email, password);
        put(
          changed
              ? state.copyWith(done: true)
              : state.copyWith(codeSentTo: email),
        );
      },
      known: (e) => switch (e) {
        InvalidCredentialsException() => state.copyWith(
          passwordError: AuthProblem.wrongPassword,
        ),
        EmailTakenException() => state.copyWith(
          emailError: AuthProblem.emailTaken,
        ),
        InvalidEmailException() => state.copyWith(
          emailError: AuthProblem.invalidEmail,
        ),
        _ => null,
      },
    );
  }
}

/// Réglages · « Changer le mot de passe »: the current one, then the new.
class ChangePasswordCubit extends AuthFormCubit {
  ChangePasswordCubit(super.auth);

  Future<void> submit(String current, String next) async {
    final weak = !Credentials.isStrongEnough(next);
    if (current.isEmpty || weak) {
      return put(
        state.cleared.copyWith(
          passwordError: current.isEmpty ? AuthProblem.wrongPassword : null,
          newPasswordError: weak ? AuthProblem.passwordTooShort : null,
        ),
      );
    }
    await submitting(
      () async {
        await auth.changePassword(current, next);
        put(state.copyWith(done: true));
      },
      known: (e) => switch (e) {
        InvalidCredentialsException() => state.copyWith(
          passwordError: AuthProblem.wrongPassword,
        ),
        WeakPasswordException() => state.copyWith(
          newPasswordError: AuthProblem.passwordTooShort,
        ),
        _ => null,
      },
    );
  }
}

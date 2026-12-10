import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_repository.dart';

/// What went wrong on an auth form. The screens turn it into text
/// (`authProblemText`), so the cubits stay free of Flutter's context.
enum AuthProblem {
  invalidEmail,
  wrongCredentials,
  wrongPassword,
  emailTaken,
  sameEmail,
  passwordTooShort,
  tooManyRequests,
  unexpected,
}

const _keep = Object();

/// State of the sign-in, sign-up, forgot-password and new-password forms.
@immutable
class AuthFormState {
  const AuthFormState({
    this.emailError,
    this.passwordError,
    this.newPasswordError,
    this.notice,
    this.busy = false,
    this.offline = 0,
    this.accepted = false,
    this.filled = false,
    this.codeSentTo,
    this.done = false,
  });

  /// Shown under the e-mail / password / new password field, or in a box
  /// above the button.
  final AuthProblem? emailError;
  final AuthProblem? passwordError;
  final AuthProblem? newPasswordError;
  final AuthProblem? notice;

  /// A request is on its way (button shows the loader).
  final bool busy;

  /// How many times the network was missing: the screen shows its
  /// « Pas de connexion » banner each time this changes.
  final int offline;

  /// Sign-up only: terms accepted, and both fields typed in.
  final bool accepted;
  final bool filled;

  /// A code was e-mailed to this address: the screen opens the code screen.
  final String? codeSentTo;

  /// The form's change is made (new password saved, address changed).
  final bool done;

  bool get ready => accepted && filled;

  AuthFormState copyWith({
    Object? emailError = _keep,
    Object? passwordError = _keep,
    Object? newPasswordError = _keep,
    Object? notice = _keep,
    bool? busy,
    int? offline,
    bool? accepted,
    bool? filled,
    Object? codeSentTo = _keep,
    bool? done,
  }) => AuthFormState(
    emailError: emailError == _keep
        ? this.emailError
        : emailError as AuthProblem?,
    passwordError: passwordError == _keep
        ? this.passwordError
        : passwordError as AuthProblem?,
    newPasswordError: newPasswordError == _keep
        ? this.newPasswordError
        : newPasswordError as AuthProblem?,
    notice: notice == _keep ? this.notice : notice as AuthProblem?,
    busy: busy ?? this.busy,
    offline: offline ?? this.offline,
    accepted: accepted ?? this.accepted,
    filled: filled ?? this.filled,
    codeSentTo: codeSentTo == _keep ? this.codeSentTo : codeSentTo as String?,
    done: done ?? this.done,
  );

  /// The same state with no error shown.
  AuthFormState get cleared => copyWith(
    emailError: null,
    passwordError: null,
    newPasswordError: null,
    notice: null,
  );
}

/// Shared behaviour of the auth forms: clearing errors as the user types,
/// running a request with the loader on, and turning the common failures
/// (no network, too many requests, anything unexpected) into state.
abstract class AuthFormCubit extends Cubit<AuthFormState> {
  AuthFormCubit(this.auth) : super(const AuthFormState());

  final AuthRepository auth;

  /// A field changed: errors go away.
  void edited() => put(state.cleared);

  /// [emit], unless the screen has closed meanwhile (a sign-in that
  /// succeeds takes the user away before the request returns).
  @protected
  void put(AuthFormState next) {
    if (!isClosed) emit(next);
  }

  @protected
  void offline() => put(state.copyWith(offline: state.offline + 1));

  /// Runs [request] with the loader on. [known] turns the form's own
  /// failures into a state (null: not one of them).
  @protected
  Future<void> submitting(
    Future<void> Function() request, {
    AuthFormState? Function(Exception e)? known,
  }) async {
    put(state.cleared.copyWith(busy: true, codeSentTo: null, done: false));
    try {
      await request();
    } on Exception catch (e) {
      failed(e, known: known);
    } finally {
      put(state.copyWith(busy: false));
    }
  }

  /// Turns [e] into a state: [known] first, then the common failures.
  @protected
  void failed(Exception e, {AuthFormState? Function(Exception e)? known}) {
    final mine = known?.call(e);
    if (mine != null) return put(mine);
    switch (e) {
      case NoConnectionException():
        offline();
      case TooManyRequestsException():
        put(state.copyWith(notice: AuthProblem.tooManyRequests));
      default:
        debugPrint('auth failed: $e');
        put(state.copyWith(notice: AuthProblem.unexpected));
    }
  }

  /// Google / Facebook: the browser opens; the router picks up the session.
  Future<void> social(SocialProvider provider) async {
    put(state.cleared);
    try {
      await auth.signInWith(provider);
    } on NoConnectionException {
      offline();
    } on Exception catch (e) {
      debugPrint('social sign-in failed: $e');
      put(state.copyWith(notice: AuthProblem.unexpected));
    }
  }
}

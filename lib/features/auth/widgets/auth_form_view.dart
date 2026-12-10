import 'package:flutter/widgets.dart';

import '../../../core/l10n/app_localizations.dart';
import '../logic/auth_form_cubit.dart';
import 'auth_layout.dart';

/// The words for an [AuthProblem] (null: nothing to show).
String? authProblemText(AppLocalizations l, AuthProblem? problem) =>
    switch (problem) {
      null => null,
      AuthProblem.invalidEmail => l.authInvalidEmail,
      AuthProblem.wrongCredentials => l.authWrongCredentials,
      AuthProblem.wrongPassword => l.authWrongPassword,
      AuthProblem.emailTaken => l.authEmailTaken,
      AuthProblem.sameEmail => l.authSameEmail,
      AuthProblem.passwordTooShort => l.authPasswordTooShort,
      AuthProblem.tooManyRequests => l.commonTooManyRequests,
      AuthProblem.unexpected => l.commonUnexpectedError,
    };

/// What an auth form screen does when its cubit's state changes (pass
/// [authFormChanged] as the `BlocConsumer` listener): the keyboard closes
/// when a request starts, the offline banner shows, and the next step opens.
mixin AuthFormEffects<T extends StatefulWidget> on State<T> {
  AuthFormState _seen = const AuthFormState();

  /// Says « Pas de connexion » ([OfflineBanner] on the sign-in screens).
  void showOffline();

  /// A code was e-mailed to [email].
  void onCodeSent(String email) {}

  /// The form's job is done (new password saved).
  void onDone() {}

  void authFormChanged(BuildContext context, AuthFormState now) {
    final before = _seen;
    _seen = now;
    if (now.busy && !before.busy) FocusScope.of(context).unfocus();
    if (now.offline != before.offline) showOffline();
    final sent = now.codeSentTo;
    if (sent != null && sent != before.codeSentTo) onCodeSent(sent);
    if (now.done && !before.done) onDone();
  }
}

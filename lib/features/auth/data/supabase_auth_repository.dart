import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'auth_repository.dart';

/// Accounts through Supabase Auth: e-mail + password (confirmed with an
/// e-mailed code) and Google / Facebook (browser sign-in that comes
/// back to the app through [redirectUrl]).
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);

  factory SupabaseAuthRepository.fromInstance() =>
      SupabaseAuthRepository(sb.Supabase.instance.client.auth);

  final sb.GoTrueClient _auth;

  /// Deep link registered in AndroidManifest.xml and in Supabase
  /// (Authentication → URL Configuration → Redirect URLs).
  static const redirectUrl = 'com.debrjournya.debrjournya://login-callback';

  /// Codes live 1 hour by default in Supabase. Supabase answers the same
  /// error for a wrong and an expired code, so the age tells them apart.
  static const codeLifetime = Duration(hours: 1);
  final _sentAt = <String, DateTime>{};

  static AuthUser? _map(sb.User? u) => u == null
      ? null
      : AuthUser(id: u.id, email: u.email, hasPassword: _hasPassword(u));

  /// An e-mail identity means the account has a password (a Google account
  /// has only a `google` one).
  static bool _hasPassword(sb.User u) {
    final providers = u.appMetadata['providers'];
    if (providers is List) return providers.contains('email');
    return (u.appMetadata['provider'] ?? 'email') == 'email';
  }

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  /// The stream's errors are [linkProblems], or already logged by Supabase.
  Stream<sb.AuthState> get _events =>
      _auth.onAuthStateChange.handleError((Object _) {});

  @override
  Stream<AuthUser?> get changes => _events
      .where((s) => s.event != sb.AuthChangeEvent.passwordRecovery)
      .map((s) => _map(s.session?.user));

  @override
  Stream<void> get passwordRecovery => _events
      .where((s) => s.event == sb.AuthChangeEvent.passwordRecovery)
      .map((_) {});

  @override
  Stream<LinkProblem> get linkProblems => _auth.onAuthStateChange.transform(
    StreamTransformer.fromHandlers(
      handleData: (_, _) {},
      handleError: (Object error, _, EventSink<LinkProblem> sink) {
        final problem = _linkProblem(error);
        if (problem != null) sink.add(problem);
      },
    ),
  );

  /// What went wrong with a link; null for the stream's other errors (the
  /// session that couldn't refresh, offline…).
  static LinkProblem? _linkProblem(Object error) {
    if (error is! sb.AuthException) return null;
    // supabase_flutter puts the link's error_code in statusCode, and its
    // error in code.
    const expired = {
      'otp_expired',
      'flow_state_not_found',
      'flow_state_expired',
      'bad_code_verifier',
    };
    if (expired.contains(error.code) || expired.contains(error.statusCode)) {
      return LinkProblem.expired;
    }
    // The sign-in was started on another phone, or finished already.
    if (error.message.startsWith('Code verifier could not be found')) {
      return LinkProblem.expired;
    }
    return switch (error.code) {
      'access_denied' => LinkProblem.cancelled,
      'server_error' || 'invalid_request' => LinkProblem.failed,
      _ => null,
    };
  }

  @override
  Future<AuthUser?> signUp(String email, String password) => _guard(() async {
    final res = await _auth.signUp(email: email, password: password);
    // « Confirm email » off: the account is signed in at once.
    if (res.session != null) return _map(res.user);
    // An already-confirmed e-mail comes back without identities (Supabase
    // hides whether the account exists from the API).
    if (res.user != null && (res.user!.identities ?? const []).isEmpty) {
      throw const EmailTakenException();
    }
    _sentAt[email] = DateTime.now();
    return null;
  });

  @override
  Future<AuthUser> signIn(String email, String password) => _guard(() async {
    final res = await _auth.signInWithPassword(
      email: email,
      password: password,
    );
    return _map(res.user)!;
  });

  @override
  Future<void> sendCode(String email, CodePurpose purpose) => _guard(() async {
    switch (purpose) {
      case CodePurpose.signUp:
        await _auth.resend(type: sb.OtpType.signup, email: email);
      case CodePurpose.emailChange:
        await _auth.resend(type: sb.OtpType.emailChange, email: email);
      case CodePurpose.recovery:
        await _auth.resetPasswordForEmail(email, redirectTo: redirectUrl);
    }
    _sentAt[email] = DateTime.now();
  });

  @override
  Future<AuthUser> verifyCode(String email, String code, CodePurpose purpose) =>
      _guard(() async {
        try {
          final res = await _auth.verifyOTP(
            type: switch (purpose) {
              CodePurpose.signUp => sb.OtpType.signup,
              CodePurpose.recovery => sb.OtpType.recovery,
              CodePurpose.emailChange => sb.OtpType.emailChange,
            },
            email: email,
            token: code,
          );
          return _map(res.user)!;
        } on sb.AuthException catch (e) {
          if (e.code == 'otp_expired' || e.statusCode == '403') {
            final sent = _sentAt[email];
            final old =
                sent != null && DateTime.now().difference(sent) >= codeLifetime;
            throw old
                ? const CodeExpiredException()
                : const InvalidCodeException();
          }
          rethrow;
        }
      });

  @override
  Future<void> updatePassword(String password) => _guard(() async {
    await _auth.updateUser(sb.UserAttributes(password: password));
  });

  /// Supabase changes an address without asking for the password: signing
  /// in again with it is the check. Same account, so nothing else moves.
  Future<void> _checkPassword(String password) async {
    final email = _auth.currentUser?.email;
    if (email == null) throw const InvalidCredentialsException();
    await _auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<bool> changeEmail(String newEmail, String password) =>
      _guard(() async {
        await _checkPassword(password);
        // « Confirm email » off: Supabase moves the address at once.
        // Otherwise it e-mails a code to the new address (and, with « Secure
        // email change » on, a second one to the current address: keep it
        // off, see Docs/setup/auth_providers.md).
        final res = await _auth.updateUser(sb.UserAttributes(email: newEmail));
        if (res.user?.email == newEmail) return true;
        _sentAt[newEmail] = DateTime.now();
        return false;
      });

  @override
  Future<void> changePassword(String current, String next) => _guard(() async {
    await _checkPassword(current);
    await _auth.updateUser(sb.UserAttributes(password: next));
  });

  @override
  Future<void> signInWith(SocialProvider provider) => _guard(() async {
    await _auth.signInWithOAuth(
      provider == SocialProvider.google
          ? sb.OAuthProvider.google
          : sb.OAuthProvider.facebook,
      redirectTo: redirectUrl,
      authScreenLaunchMode: sb.LaunchMode.externalApplication,
    );
  });

  @override
  Future<void> signOut() => _auth.signOut();

  /// Turns Supabase errors into the app's exceptions.
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on SocketException {
      throw const NoConnectionException();
    } on sb.AuthRetryableFetchException catch (e) {
      // Same type for a 5xx answer (e.g. the SMTP login refused): the
      // server was reached, so it is not « no connection ».
      if (e.statusCode != null) rethrow;
      throw const NoConnectionException();
    } on sb.AuthWeakPasswordException {
      throw const WeakPasswordException();
    } on sb.AuthException catch (e) {
      throw switch (e.code) {
        'invalid_credentials' => const InvalidCredentialsException(),
        'email_not_confirmed' => const EmailNotConfirmedException(),
        'user_already_exists' || 'email_exists' => const EmailTakenException(),
        'email_address_invalid' => const InvalidEmailException(),
        'weak_password' => const WeakPasswordException(),
        'over_email_send_rate_limit' ||
        'over_request_rate_limit' => const TooManyRequestsException(),
        _ when e.statusCode == '429' => const TooManyRequestsException(),
        _ => e,
      };
    }
  }
}

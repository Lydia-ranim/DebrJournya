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

  static AuthUser? _map(sb.User? u) =>
      u == null ? null : AuthUser(id: u.id, email: u.email);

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
    if (purpose == CodePurpose.signUp) {
      await _auth.resend(type: sb.OtpType.signup, email: email);
    } else {
      await _auth.resetPasswordForEmail(email, redirectTo: redirectUrl);
    }
    _sentAt[email] = DateTime.now();
  });

  @override
  Future<AuthUser> verifyCode(String email, String code, CodePurpose purpose) =>
      _guard(() async {
        try {
          final res = await _auth.verifyOTP(
            type: purpose == CodePurpose.signUp
                ? sb.OtpType.signup
                : sb.OtpType.recovery,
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
    } on sb.AuthRetryableFetchException {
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

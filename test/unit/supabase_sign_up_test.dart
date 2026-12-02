import 'dart:convert';

import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/data/supabase_auth_repository.dart';
import 'package:debrjournya/features/auth/domain/credentials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// What the app really sends to Supabase to create and confirm an account.
void main() {
  const email = 'amina@exemple.com';
  final code = '12345678'.substring(0, Credentials.codeLength);
  late List<http.Request> sent;

  SupabaseAuthRepository repo([int status = 200, Object? body]) {
    sent = [];
    return SupabaseAuthRepository(
      sb.GoTrueClient(
        url: 'https://example.test/auth/v1',
        autoRefreshToken: false,
        flowType: sb.AuthFlowType.implicit,
        httpClient: MockClient((request) async {
          sent.add(request);
          return http.Response(
            jsonEncode(body ?? _session),
            status,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
  }

  Map<String, dynamic> json() =>
      jsonDecode(sent.single.body) as Map<String, dynamic>;

  test('sign-up asks for no link', () async {
    await repo().signUp(email, 'motdepasse1');
    expect(sent.single.url.path, '/auth/v1/signup');
    expect(sent.single.url.queryParameters, isNot(contains('redirect_to')));
    expect(json(), containsPair('email', email));
  });

  test('« Confirm email » off: the answer holds a session, the user is '
      'signed in without a code', () async {
    final user = await repo().signUp(email, 'motdepasse1');
    expect(user?.email, email);
  });

  test('« Confirm email » on: no session, a code was sent', () async {
    final user = await repo(200, _user).signUp(email, 'motdepasse1');
    expect(user, isNull);
  });

  test('the code is verified as a sign-up and signs the user in', () async {
    final user = await repo().verifyCode(email, code, CodePurpose.signUp);
    expect(sent.single.url.path, '/auth/v1/verify');
    expect(json(), containsPair('type', 'signup'));
    expect(json(), containsPair('email', email));
    expect(json(), containsPair('token', code));
    expect(user.email, email);
  });

  test(
    '« Renvoyer le code » resends the sign-up code, without a link',
    () async {
      await repo().sendCode(email, CodePurpose.signUp);
      expect(sent.single.url.path, '/auth/v1/resend');
      expect(json(), containsPair('type', 'signup'));
      expect(sent.single.url.queryParameters, isNot(contains('redirect_to')));
    },
  );

  test('a password reset still carries its link back to the app', () async {
    await repo().sendCode(email, CodePurpose.recovery);
    expect(sent.single.url.path, '/auth/v1/recover');
    expect(
      sent.single.url.queryParameters['redirect_to'],
      SupabaseAuthRepository.redirectUrl,
    );
  });

  for (final (status, error, matcher) in [
    (403, 'otp_expired', isA<InvalidCodeException>()),
    (429, 'over_request_rate_limit', isA<TooManyRequestsException>()),
  ]) {
    test('code refused: $error', () async {
      await expectLater(
        repo(status, {
          'code': status,
          'error_code': error,
          'msg': 'refused',
        }).verifyCode(email, code, CodePurpose.signUp),
        throwsA(matcher),
      );
    });
  }
}

final _user = {
  'id': '00000000-0000-0000-0000-000000000001',
  'aud': 'authenticated',
  'role': 'authenticated',
  'email': 'amina@exemple.com',
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'identities': [
    {
      'id': '1',
      'identity_id': '1',
      'user_id': '00000000-0000-0000-0000-000000000001',
      'identity_data': <String, dynamic>{},
      'provider': 'email',
      'created_at': '2026-11-29T00:00:00Z',
      'last_sign_in_at': '2026-11-29T00:00:00Z',
      'updated_at': '2026-11-29T00:00:00Z',
    },
  ],
  'created_at': '2026-11-29T00:00:00Z',
};

/// A well-formed JWT (never checked by the client).
final _jwt = [
  base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')),
  base64Url.encode(utf8.encode('{"exp":4102444800,"sub":"1"}')),
  'c2ln',
].map((p) => p.replaceAll('=', '')).join('.');

final _session = {
  'access_token': _jwt,
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'r',
  'user': _user,
};

import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/data/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Errors of a sign-in link arrive on Supabase's auth stream.
void main() {
  sb.GoTrueClient client() => sb.GoTrueClient(
    url: 'https://example.test/auth/v1',
    autoRefreshToken: false,
    flowType: sb.AuthFlowType.implicit,
    httpClient: MockClient((_) async => http.Response('{}', 200)),
  );

  Future<List<LinkProblem>> problems(Object error) async {
    final auth = client();
    final found = <LinkProblem>[];
    final repo = SupabaseAuthRepository(auth);
    final sub = repo.linkProblems.listen(found.add);
    // An error on the stream must not reach the zone as unhandled.
    final others = [
      repo.changes.listen((_) {}),
      repo.passwordRecovery.listen((_) {}),
    ];
    // ignore: invalid_use_of_internal_member
    auth.notifyException(error);
    await pumpEventQueue();
    await sub.cancel();
    for (final s in others) {
      await s.cancel();
    }
    return found;
  }

  for (final (name, error, expected) in <(String, Object, LinkProblem)>[
    (
      'used twice',
      const sb.AuthApiException('x', code: 'flow_state_not_found'),
      LinkProblem.expired,
    ),
    (
      'too late',
      const sb.AuthApiException('x', code: 'flow_state_expired'),
      LinkProblem.expired,
    ),
    (
      'expired e-mail link (from the URL)',
      const sb.AuthException(
        'Email link is invalid or has expired',
        statusCode: 'otp_expired',
        code: 'access_denied',
      ),
      LinkProblem.expired,
    ),
    (
      'asked for on another phone',
      const sb.AuthException(
        'Code verifier could not be found in local storage.',
      ),
      LinkProblem.expired,
    ),
    (
      'Google: cancelled',
      const sb.AuthException('The user denied', code: 'access_denied'),
      LinkProblem.cancelled,
    ),
    (
      'Google: refused by the server',
      const sb.AuthException(
        'Unable to exchange external code',
        statusCode: 'unexpected_failure',
        code: 'server_error',
      ),
      LinkProblem.failed,
    ),
  ]) {
    test(name, () async => expect(await problems(error), [expected]));
  }

  test('a session that can’t refresh is not a link problem', () async {
    expect(await problems(sb.AuthRetryableFetchException()), isEmpty);
    expect(
      await problems(
        const sb.AuthApiException('x', code: 'refresh_token_not_found'),
      ),
      isEmpty,
    );
  });
}

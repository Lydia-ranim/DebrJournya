import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/data/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Supabase's answers, as seen in the project's logs → the app's errors.
void main() {
  SupabaseAuthRepository answering(int status, String code) =>
      SupabaseAuthRepository(
        sb.GoTrueClient(
          url: 'https://example.test/auth/v1',
          autoRefreshToken: false,
          flowType: sb.AuthFlowType.implicit,
          httpClient: MockClient(
            (_) async => http.Response(
              '{"code":$status,"error_code":"$code","msg":"refused"}',
              status,
              headers: {'content-type': 'application/json'},
            ),
          ),
        ),
      );

  for (final (status, code, matcher) in [
    (400, 'email_address_invalid', isA<InvalidEmailException>()),
    (429, 'over_email_send_rate_limit', isA<TooManyRequestsException>()),
    (422, 'user_already_exists', isA<EmailTakenException>()),
  ]) {
    test('sign-up refused: $code', () async {
      await expectLater(
        answering(status, code).signUp('mg@gmail.com', 'motdepasse'),
        throwsA(matcher),
      );
    });
  }
}

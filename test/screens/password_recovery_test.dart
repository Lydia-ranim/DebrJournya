import 'package:debrjournya/core/widgets/app_button.dart';
import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/forgot_password_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> _wait(WidgetTester tester, [int ms = 1000]) async {
  for (var t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  screenGoldens(
    'auth_forgot',
    () => const ForgotPasswordScreen(initialEmail: 'amina@exemple.com'),
  );
  robustnessTests('Mot de passe oublié', () => const ForgotPasswordScreen());

  testWidgets('forgot password e-mails a reset link', (tester) async {
    final repo = FakeAuthRepository(delay: Duration.zero);
    String? sent;
    await tester.pumpWidget(
      harness(
        ForgotPasswordScreen(
          initialEmail: 'Amina@Exemple.com',
          onCodeSent: (e) => sent = e,
        ),
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      ),
    );
    await tester.tap(find.byType(AppButton));
    await _wait(tester, 300);
    expect(sent, 'amina@exemple.com');
    expect(repo.linksSent, [('amina@exemple.com', CodePurpose.recovery)]);
  });

  testWidgets('an address the server refuses is shown on the field', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const ForgotPasswordScreen(initialEmail: 'mg@gmail.com'),
        overrides: [authRepositoryProvider.overrideWithValue(_Refusing())],
      ),
    );
    await tester.tap(find.byType(AppButton));
    await _wait(tester, 300);
    expect(find.text('Adresse e-mail invalide.'), findsOneWidget);
  });
}

class _Refusing extends FakeAuthRepository {
  @override
  Future<void> sendCode(String email, CodePurpose purpose) async =>
      throw const InvalidEmailException();
}

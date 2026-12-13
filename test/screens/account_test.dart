import 'package:debrjournya/core/widgets/app_button.dart';
import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/settings/change_email_screen.dart';
import 'package:debrjournya/features/settings/change_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const _email = 'amina@exemple.com';
const _password = 'motdepasse';

FakeAuthRepository _repo({bool confirmEmail = false, bool offline = false}) =>
    FakeAuthRepository(
      delay: Duration.zero,
      confirmEmail: confirmEmail,
      offline: offline,
      accounts: {_email: _password, 'pris@exemple.com': 'autre-mdp'},
      signedIn: const AuthUser(id: 'fake-amina', email: _email),
    );

List<Override> _signedIn([FakeAuthRepository? repo]) => [
  authRepositoryProvider.overrideWithValue(repo ?? _repo()),
];

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _field(int i) => find.byType(TextField).at(i);

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  Widget email({
    VoidCallback? onBack,
    Future<bool> Function(String)? onCodeSent,
    VoidCallback? onDone,
  }) => ChangeEmailScreen(
    onBack: onBack ?? () {},
    onCodeSent: onCodeSent ?? (_) async => false,
    onDone: onDone ?? () {},
  );

  Widget password({VoidCallback? onDone}) =>
      ChangePasswordScreen(onBack: () {}, onDone: onDone ?? () {});

  group('Changer d’e-mail', () {
    screenGoldens('d2_change_email', email, overrides: _signedIn);
    robustnessTests('d2_change_email', email, overrides: _signedIn);

    testWidgets('shows the current address', (tester) async {
      await tester.pumpWidget(harness(email(), overrides: _signedIn()));
      expect(find.textContaining(_email), findsOneWidget);
    });

    testWidgets('checks the address and the password first', (tester) async {
      await tester.pumpWidget(harness(email(), overrides: _signedIn()));
      await tester.enterText(_field(0), 'pas-un-email');
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(find.text('Adresse e-mail invalide.'), findsOneWidget);
      expect(find.text('Mot de passe incorrect.'), findsOneWidget);

      await tester.enterText(_field(0), ' Amina@Exemple.com ');
      await tester.enterText(_field(1), _password);
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(find.text('C’est déjà ton adresse.'), findsOneWidget);

      await tester.enterText(_field(0), 'pris@exemple.com');
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(
        find.text('Un compte existe déjà avec cette adresse. Connecte-toi.'),
        findsOneWidget,
      );
    });

    testWidgets('a wrong password changes nothing', (tester) async {
      final repo = _repo();
      await tester.pumpWidget(harness(email(), overrides: _signedIn(repo)));
      await tester.enterText(_field(0), 'nouvelle@exemple.com');
      await tester.enterText(_field(1), 'faux');
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(find.text('Mot de passe incorrect.'), findsOneWidget);
      expect(repo.currentUser?.email, _email);
    });

    testWidgets('« Confirm email » off: changed at once', (tester) async {
      final repo = _repo();
      var done = 0;
      await tester.pumpWidget(
        harness(email(onDone: () => done++), overrides: _signedIn(repo)),
      );
      await tester.enterText(_field(0), 'nouvelle@exemple.com');
      await tester.enterText(_field(1), _password);
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(done, 1);
      expect(repo.currentUser?.email, 'nouvelle@exemple.com');
    });

    testWidgets('« Confirm email » on: the link screen, then back', (
      tester,
    ) async {
      final repo = _repo(confirmEmail: true);
      final sent = <String>[];
      var done = 0;
      var back = 0;
      await tester.pumpWidget(
        harness(
          email(
            onBack: () => back++,
            onCodeSent: (e) async {
              sent.add(e);
              return true;
            },
            onDone: () => done++,
          ),
          overrides: _signedIn(repo),
        ),
      );
      await tester.enterText(_field(0), 'nouvelle@exemple.com');
      await tester.enterText(_field(1), _password);
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(sent, ['nouvelle@exemple.com']);
      expect(back, 1, reason: 'closes: the address changes with the link');
      expect(done, 0, reason: 'no « E-mail modifié » yet');
      expect(repo.currentUser?.email, _email, reason: 'waits for the link');
    });

    testWidgets('offline: the banner', (tester) async {
      await tester.pumpWidget(
        harness(email(), overrides: _signedIn(_repo(offline: true))),
      );
      await tester.enterText(_field(0), 'nouvelle@exemple.com');
      await tester.enterText(_field(1), _password);
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(find.textContaining('Pas de connexion'), findsOneWidget);
    });
  });

  group('Changer le mot de passe', () {
    screenGoldens('d2_change_password', password, overrides: _signedIn);
    robustnessTests('d2_change_password', password, overrides: _signedIn);

    testWidgets('the current one must be right, the new one long enough', (
      tester,
    ) async {
      final repo = _repo();
      var done = 0;
      await tester.pumpWidget(
        harness(password(onDone: () => done++), overrides: _signedIn(repo)),
      );
      await tester.enterText(_field(1), 'court');
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(find.text('Mot de passe incorrect.'), findsOneWidget);
      expect(find.text('8 caractères minimum.'), findsWidgets);

      await tester.enterText(_field(0), 'faux');
      await tester.enterText(_field(1), 'nouveau-mdp');
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(find.text('Mot de passe incorrect.'), findsOneWidget);
      expect(done, 0);

      await tester.enterText(_field(0), _password);
      await tester.tap(find.byType(AppButton));
      await _wait(tester);
      expect(done, 1);
      // The fake answers through real timers: outside the test clock.
      await tester.runAsync(() async {
        await repo.signOut();
        await expectLater(repo.signIn(_email, _password), throwsException);
        expect((await repo.signIn(_email, 'nouveau-mdp')).email, _email);
      });
    });
  });
}

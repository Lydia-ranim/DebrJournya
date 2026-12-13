import 'package:debrjournya/core/widgets/app_button.dart';
import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/email_link_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const _email = 'amina@exemple.com';

class _TooMany extends FakeAuthRepository {
  _TooMany() : super(delay: Duration.zero, accounts: {_email: 'motdepasse1'});

  @override
  Future<AuthUser> checkConfirmed(String email) =>
      throw const TooManyRequestsException();
}

Future<void> _wait(WidgetTester tester, [int ms = 1000]) async {
  for (var t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

List<Override> _auth(FakeAuthRepository repo) => [
  authRepositoryProvider.overrideWithValue(repo),
];

/// A new account waiting for its link.
FakeAuthRepository _pending({bool opened = false}) {
  final repo = FakeAuthRepository(
    delay: Duration.zero,
    confirmEmail: true,
    autoConfirm: false,
    unconfirmed: {_email: 'motdepasse1'},
  );
  if (opened) repo.openLink(_email);
  return repo;
}

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  // Designed by Claude in the A5 style (no mockup): 0:42 left.
  screenGoldens(
    'a5_link',
    () => const EmailLinkScreen(
      email: _email,
      resendAfter: Duration(seconds: 42),
    ),
  );

  screenGoldens(
    'a5_link_not_yet',
    () => const EmailLinkScreen(
      email: _email,
      resendAfter: Duration(seconds: 42),
    ),
    overrides: () => _auth(_pending()),
    before: (tester) async {
      await tester.tap(find.byType(AppButton));
      await _wait(tester, 200);
    },
  );

  robustnessTests('A5', () => const EmailLinkScreen(email: _email));
  robustnessTests(
    'A5 recovery',
    () => const EmailLinkScreen(email: _email, purpose: CodePurpose.recovery),
  );

  testWidgets('sign-up: « Vérifie ta boîte mail », the address, the spam '
      'hint, no code boxes', (tester) async {
    await tester.pumpWidget(harness(const EmailLinkScreen(email: _email)));
    expect(find.text('Vérifie ta boîte mail'), findsOneWidget);
    expect(find.textContaining(_email), findsOneWidget);
    expect(find.text('Rien reçu ? Regarde dans les spams.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('J’ai confirmé mon adresse'), findsOneWidget);
  });

  testWidgets('« J’ai confirmé » before opening the link: not yet', (
    tester,
  ) async {
    var done = 0;
    await tester.pumpWidget(
      harness(
        EmailLinkScreen(email: _email, onDone: () => done++),
        overrides: _auth(_pending()),
      ),
    );
    await tester.tap(find.byType(AppButton));
    await _wait(tester, 200);
    expect(
      find.text(
        'Ton adresse n’est pas encore confirmée. Ouvre le lien reçu par e-mail.',
      ),
      findsOneWidget,
    );
    expect(done, 0);
  });

  testWidgets('link opened, then « J’ai confirmé »: signed in', (tester) async {
    var done = 0;
    final repo = _pending(opened: true);
    await tester.pumpWidget(
      harness(
        EmailLinkScreen(email: _email, onDone: () => done++),
        overrides: _auth(repo),
      ),
    );
    await tester.tap(find.byType(AppButton));
    await _wait(tester, 200);
    expect(done, 1);
    expect(repo.currentUser?.email, _email);
  });

  testWidgets('back from the mail app: checked without a tap', (tester) async {
    var done = 0;
    final repo = _pending(opened: true);
    await tester.pumpWidget(
      harness(
        EmailLinkScreen(email: _email, onDone: () => done++),
        overrides: _auth(repo),
      ),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _wait(tester, 200);
    expect(done, 1);
  });

  testWidgets('back from the mail app, link not opened: no notice', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const EmailLinkScreen(email: _email),
        overrides: _auth(_pending()),
      ),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _wait(tester, 200);
    expect(find.textContaining('pas encore confirmée'), findsNothing);
  });

  testWidgets('too many attempts (server) is said as such', (tester) async {
    await tester.pumpWidget(
      harness(
        const EmailLinkScreen(email: _email),
        overrides: _auth(_TooMany()),
      ),
    );
    await tester.tap(find.byType(AppButton));
    await _wait(tester, 200);
    expect(find.textContaining('Trop de demandes'), findsOneWidget);
  });

  testWidgets('recovery: « Lien envoyé », the button goes back', (
    tester,
  ) async {
    var done = 0;
    final repo = FakeAuthRepository(delay: Duration.zero);
    await tester.pumpWidget(
      harness(
        EmailLinkScreen(
          email: _email,
          purpose: CodePurpose.recovery,
          resendAfter: const Duration(seconds: 1),
          onDone: () => done++,
        ),
        overrides: _auth(repo),
      ),
    );
    expect(find.text('Lien envoyé'), findsOneWidget);
    expect(find.textContaining('nouveau mot de passe'), findsOneWidget);
    await _wait(tester, 1500);
    await tester.tap(find.text('Renvoyer l’e-mail'));
    await _wait(tester, 200);
    expect(repo.linksSent, [(_email, CodePurpose.recovery)]);
    await tester.tap(find.text('Retour à la connexion'));
    expect(done, 1);
  });

  testWidgets('new address: « Terminé » closes', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      harness(
        EmailLinkScreen(
          email: _email,
          purpose: CodePurpose.emailChange,
          onDone: () => done++,
        ),
      ),
    );
    expect(find.text('Confirme ta nouvelle adresse'), findsOneWidget);
    await tester.tap(find.text('Terminé'));
    expect(done, 1);
  });

  testWidgets('without a server, the screen says no e-mail is sent', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(const EmailLinkScreen(email: _email, preview: true)),
    );
    expect(find.textContaining('Aperçu sans serveur'), findsOneWidget);
  });

  testWidgets('no network: banner', (tester) async {
    final repo = _pending()..offline = true;
    await tester.pumpWidget(
      harness(const EmailLinkScreen(email: _email), overrides: _auth(repo)),
    );
    await tester.tap(find.byType(AppButton));
    await _wait(tester, 200);
    expect(
      find.text('Pas de connexion. Réessaie dans un instant.'),
      findsOneWidget,
    );
    await _wait(tester, 5000);
  });

  testWidgets('"Changer d’adresse" goes back to the form', (tester) async {
    var back = 0;
    await tester.pumpWidget(
      harness(EmailLinkScreen(email: _email, onChangeEmail: () => back++)),
    );
    await tester.tapOnText(find.textRange.ofSubstring('Changer d’adresse'));
    expect(back, 1);
  });

  testWidgets('the countdown reaches zero and offers to resend', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const EmailLinkScreen(email: _email, resendAfter: Duration(seconds: 3)),
      ),
    );
    expect(find.text('Renvoyer l’e-mail dans 0:03'), findsOneWidget);
    await _wait(tester, 1000);
    expect(find.text('Renvoyer l’e-mail dans 0:02'), findsOneWidget);
    await _wait(tester, 2500);
    expect(find.text('Renvoyer l’e-mail'), findsOneWidget);
  });
}

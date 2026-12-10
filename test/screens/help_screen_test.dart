import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/widgets/app_button.dart';
import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/help/help_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const _question2 = 'Comment l’employeur me contacte ?';
const _answer1 =
    'Oui, chercher et postuler est gratuit pour les étudiants. Les '
    'employeurs publient jusqu’à 3 annonces actives gratuitement.';

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  Widget help([HelpTab tab = HelpTab.help]) =>
      HelpScreen(initial: tab, onBack: () {});

  List<Override> student([FakeBackend? backend]) =>
      signedInAs(FakeSeed.student, backend: backend);

  List<Override> signedOut() => [
    authRepositoryProvider.overrideWithValue(
      FakeAuthRepository(delay: Duration.zero),
    ),
  ];

  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
  }

  screenGoldens('d5_help', help, height: 1000, overrides: student);
  screenGoldens(
    'd5_privacy',
    () => help(HelpTab.privacy),
    height: 1000,
    overrides: signedOut,
  );
  robustnessTests('d5_help', help, overrides: student);
  robustnessTests('d5_terms', () => help(HelpTab.terms), overrides: signedOut);

  testWidgets('FAQ: the first answer is open; a question opens and closes', (
    tester,
  ) async {
    await tester.pumpWidget(harness(help(), overrides: student()));
    expect(find.text(_answer1), findsOneWidget);
    expect(find.textContaining('Ton numéro reste caché'), findsNothing);
    await tester.tap(find.text(_question2));
    await tester.pump();
    expect(find.textContaining('Ton numéro reste caché'), findsOneWidget);
    await tester.tap(find.text(_question2));
    await tester.pump();
    expect(find.textContaining('Ton numéro reste caché'), findsNothing);
  });

  testWidgets('tabs change the title and the text', (tester) async {
    await tester.pumpWidget(harness(help(), overrides: student()));
    expect(find.text('Aide'), findsNWidgets(2)); // title + tab
    await tester.tap(find.text('CGU'));
    await tester.pump();
    expect(find.text('Conditions d’utilisation'), findsOneWidget);
    expect(find.text('Le service'), findsOneWidget);
    await tester.tap(find.text('Confidentialité'));
    await tester.pump();
    expect(find.text('Confidentialité'), findsNWidgets(2));
    expect(find.text('Tes droits (loi 18-07)'), findsOneWidget);
  });

  testWidgets('before sign-in: no form', (tester) async {
    await tester.pumpWidget(harness(help(), overrides: signedOut()));
    expect(find.text('Connecte-toi pour nous écrire.'), findsOneWidget);
    expect(find.byType(AppButton), findsNothing);
  });

  testWidgets('« Nous écrire »: too short, then sent with the subject '
      'picked; the box empties', (tester) async {
    final backend = testBackend();
    await tester.pumpWidget(harness(help(), overrides: student(backend)));
    final box = find.byType(TextField);
    await scrollTo(tester, find.byType(AppButton));
    await tester.enterText(box, 'Bug');
    await tester.tap(find.byType(AppButton));
    await _wait(tester);
    expect(find.text('Écris au moins 10 caractères.'), findsOneWidget);
    expect(backend.supportMessages, isEmpty);

    await tester.tap(find.text('Problème avec une candidature'));
    await _wait(tester);
    await tester.tap(find.text('Mon compte').last);
    await _wait(tester);
    await tester.enterText(box, 'Je n’arrive pas à changer mon e-mail.');
    await scrollTo(tester, find.byType(AppButton));
    await tester.tap(find.byType(AppButton));
    await _wait(tester);
    expect(backend.supportMessages.single.subject, 'account');
    expect(backend.supportMessages.single.uid, FakeSeed.student);
    expect(
      find.text('Message envoyé. On te répond par e-mail.'),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(box).controller!.text, isEmpty);
  });

  testWidgets('the 6th message of the day is refused', (tester) async {
    final backend = testBackend();
    await tester.runAsync(() async {
      for (var i = 0; i < 5; i++) {
        await backend.sendSupport(
          FakeSeed.student,
          'bug',
          'Message $i assez long',
        );
      }
    });
    await tester.pumpWidget(harness(help(), overrides: student(backend)));
    await tester.enterText(find.byType(TextField), 'Encore une question ici.');
    await scrollTo(tester, find.byType(AppButton));
    await tester.tap(find.byType(AppButton));
    await _wait(tester);
    expect(
      find.text(
        'Tu as envoyé beaucoup de messages aujourd’hui. Réessaie demain.',
      ),
      findsOneWidget,
    );
    expect(backend.supportMessages, hasLength(5));
  });

  testWidgets('offline: the banner, the text stays', (tester) async {
    final backend = testBackend(offline: true);
    await tester.pumpWidget(harness(help(), overrides: student(backend)));
    await tester.enterText(find.byType(TextField), 'Une vraie question ici.');
    await scrollTo(tester, find.byType(AppButton));
    await tester.tap(find.byType(AppButton));
    await _wait(tester);
    expect(find.textContaining('Pas de connexion'), findsOneWidget);
    expect(find.text('Une vraie question ici.'), findsOneWidget);
  });
}

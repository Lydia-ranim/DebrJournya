import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/storage/preferences.dart';
import 'package:debrjournya/core/widgets/app_text_field.dart';
import 'package:debrjournya/features/employer/company_screen.dart';
import 'package:debrjournya/features/employer/domain/employer_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// C1's sample business, as in the mockup.
const cafe = EmployerProfile(
  name: 'Café Ezzahra',
  activity: 'food',
  communeId: FakeSeed.batna,
  address: '12 rue de la République',
  phone: '+213661987654',
  description:
      'Café familial au centre-ville, ouvert 7j/7. '
      'On recrute surtout pour les week-ends.',
);

const newEmployer = 'fake-nouveau@example.com';

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  Widget c1({VoidCallback? onDone, EmployerProfile? initial}) =>
      CompanyScreen(onDone: onDone ?? () {}, initial: initial);

  screenGoldens(
    'c1_company',
    () => c1(initial: cafe),
    height: 1060,
    overrides: () => signedInAs(newEmployer),
  );
  robustnessTests(
    'C1',
    () => c1(initial: cafe),
    overrides: () => signedInAs(newEmployer),
  );
  robustnessTests('C1 empty', c1, overrides: () => signedInAs(newEmployer));

  Future<void> pick(
    WidgetTester tester,
    String field,
    String query,
    String option,
  ) async {
    await tester.ensureVisible(selectBoxOf(field));
    await tester.tap(selectBoxOf(field));
    await tester.pumpAndSettle();
    if (query.isNotEmpty) {
      await tester.enterText(find.byType(TextField).last, query);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  testWidgets('Continuer on an empty form lists what is missing', (
    tester,
  ) async {
    var done = 0;
    await tester.pumpWidget(
      harness(c1(onDone: () => done++), overrides: signedInAs(newEmployer)),
    );
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(done, 0);
    expect(
      find.text('Écris le nom de ton établissement (2 caractères au moins).'),
      findsOneWidget,
    );
    expect(find.text('Choisis une option.'), findsNWidgets(3));
    await tester.ensureVisible(find.text('Adresse'));
    expect(
      find.text('Écris l’adresse où les étudiants viendront travailler.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Téléphone de contact'));
    expect(
      find.text('Numéro invalide : 9 chiffres commençant par 5, 6 ou 7.'),
      findsOneWidget,
    );
  });

  testWidgets('the commune list follows the wilaya', (tester) async {
    await tester.pumpWidget(harness(c1(), overrides: signedInAs(newEmployer)));
    await tester.tap(selectBoxOf('Commune'));
    await tester.pumpAndSettle();
    expect(find.text('Choisis d’abord la wilaya.'), findsOneWidget);

    await pick(tester, 'Wilaya', 'alger', '16 · Alger');
    expect(find.text('Choisis d’abord la wilaya.'), findsNothing);
    await pick(tester, 'Commune', 'bab ezz', 'Bab Ezzouar');
    expect(find.text('Bab Ezzouar'), findsOneWidget);

    // Another wilaya: the commune no longer fits, so it is cleared.
    await pick(tester, 'Wilaya', '05', '05 · Batna');
    expect(find.text('05 · Batna'), findsOneWidget);
    expect(find.text('Bab Ezzouar'), findsNothing);
  });

  testWidgets('a saved number reads 0661 98 76 54, as typed', (tester) async {
    await tester.pumpWidget(
      harness(c1(initial: cafe), overrides: signedInAs(newEmployer)),
    );
    expect(find.text('0661 98 76 54'), findsOneWidget);
  });

  testWidgets('a French address stays left-to-right in the Arabic app', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        c1(initial: cafe),
        overrides: signedInAs(newEmployer),
        locale: const Locale('ar'),
      ),
    );
    final address = find.descendant(
      of: find.ancestor(
        of: find.text('العنوان'),
        matching: find.byType(AppTextField),
      ),
      matching: find.byType(EditableText),
    );
    expect(
      tester.widget<EditableText>(address).textDirection,
      TextDirection.ltr,
    );
  });

  testWidgets('a link in the description is refused', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      harness(
        c1(onDone: () => done++, initial: cafe),
        overrides: signedInAs(newEmployer),
      ),
    );
    await tester.enterText(
      textBoxOf('Courte description'),
      'Toutes nos offres sur www.cafe-ezzahra.dz',
    );
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(done, 0);
    expect(
      find.textContaining('Pas de numéro, d’e-mail ni de lien ici'),
      findsOneWidget,
    );
  });

  testWidgets('saving stores the profile and marks the account ready', (
    tester,
  ) async {
    final backend = testBackend();
    var done = 0;
    await tester.pumpWidget(
      harness(
        c1(onDone: () => done++),
        overrides: signedInAs(newEmployer, backend: backend),
      ),
    );
    await tester.enterText(
      textBoxOf('Nom de l’établissement'),
      'Boutique Nour',
    );
    await pick(tester, 'Type d’activité', '', 'Commerce / boutique');
    await pick(tester, 'Wilaya', 'alger', '16 · Alger');
    await pick(tester, 'Commune', 'bab ezz', 'Bab Ezzouar');
    await tester.enterText(textBoxOf('Adresse'), 'Cité 5 juillet, bât. 3');
    await tester.enterText(textBoxOf('Téléphone de contact'), '0550 11 22 33');
    await tester.ensureVisible(find.text('Continuer'));
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(done, 1);
    final saved = await backend.employer(newEmployer);
    expect(saved!.name, 'Boutique Nour');
    expect(saved.activity, 'shop');
    expect(testGeo.commune(saved.communeId)!.fr, 'Bab Ezzouar');
    expect(saved.phone, '+213550112233');
    expect(saved.verified, isFalse);
    expect(testPrefs!.getBool(PrefKeys.profileReady), isTrue);
  });

  testWidgets('offline: banner, nothing lost, saving works once back', (
    tester,
  ) async {
    final backend = testBackend(offline: true);
    var done = 0;
    await tester.pumpWidget(
      harness(
        c1(onDone: () => done++, initial: cafe),
        overrides: signedInAs(newEmployer, backend: backend),
      ),
    );
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(done, 0);
    expect(find.textContaining('Pas de connexion'), findsOneWidget);
    expect(find.text('Café Ezzahra'), findsOneWidget);

    backend.offline = false;
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(done, 1);
    expect((await backend.employer(newEmployer))!.name, 'Café Ezzahra');
    await tester.pump(const Duration(seconds: 5));
  });
}

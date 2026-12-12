import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/data/profile_repository.dart';
import 'package:debrjournya/features/help/help_screen.dart';
import 'package:debrjournya/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  var edits = 0;
  var languages = 0;
  var availability = 0;
  var signOuts = 0;
  var emailChanges = 0;
  var passwordChanges = 0;
  var changed = false;
  Object? editFailure;
  final helps = <HelpTab>[];

  void reset() {
    edits = languages = availability = signOuts = 0;
    emailChanges = passwordChanges = 0;
    changed = false;
    editFailure = null;
    helps.clear();
  }

  Widget d2(UserRole role) => SettingsScreen(
    role: role,
    onEditProfile: () async {
      if (editFailure != null) throw editFailure!;
      edits++;
    },
    onLanguage: () => languages++,
    onAvailability: role == UserRole.student ? () => availability++ : null,
    onSignOut: () async => signOuts++,
    onChangeEmail: () async {
      emailChanges++;
      return changed;
    },
    onChangePassword: () async {
      passwordChanges++;
      return changed;
    },
    onHelp: helps.add,
  );

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('« À propos »: Aide, Confidentialité, CGU open D5 on that tab', (
    tester,
  ) async {
    reset();
    await tall(tester);
    await tester.pumpWidget(
      harness(d2(UserRole.employer), overrides: signedInAs(FakeSeed.employer)),
    );
    await tester.pumpAndSettle();
    expect(find.text('À PROPOS'), findsOneWidget);
    for (final row in ['Aide', 'Confidentialité', 'Conditions d’utilisation']) {
      await tester.ensureVisible(find.text(row));
      await tester.tap(find.text(row));
      await tester.pump();
    }
    expect(helps, [HelpTab.help, HelpTab.privacy, HelpTab.terms]);
  });

  group('D2 Réglages (student)', () {
    screenGoldens(
      'd2_settings',
      () => d2(UserRole.student),
      overrides: () => signedInAs(FakeSeed.student),
    );
    robustnessTests(
      'd2_settings',
      () => d2(UserRole.student),
      overrides: () => signedInAs(FakeSeed.student),
    );

    testWidgets('her name, her number, the language, her free slots', (
      tester,
    ) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(d2(UserRole.student), overrides: signedInAs(FakeSeed.student)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Réglages'), findsOneWidget);
      expect(find.text('Yasmine Belkacem'), findsOneWidget);
      expect(find.text('+213 661 23 45 67'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Mes disponibilités'), findsOneWidget);
      expect(find.text('DebrJournya · version 1.0.0'), findsOneWidget);
    });

    testWidgets('each row calls its action', (tester) async {
      await tall(tester);
      reset();
      await tester.pumpWidget(
        harness(d2(UserRole.student), overrides: signedInAs(FakeSeed.student)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Langue'));
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier le profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mes disponibilités'));
      await tester.tap(find.text('Se déconnecter'));
      await tester.pumpAndSettle();
      expect((languages, edits, availability, signOuts), (1, 2, 1, 1));
    });

    testWidgets('« Compte »: her e-mail; each row opens its screen; a change '
        'is confirmed by a banner', (tester) async {
      await tall(tester);
      reset();
      await tester.pumpWidget(
        harness(d2(UserRole.student), overrides: signedInAs(FakeSeed.student)),
      );
      await tester.pumpAndSettle();
      expect(find.text('COMPTE'), findsOneWidget);
      expect(
        find.text(FakeSeed.student.replaceAll('fake-', '')),
        findsOneWidget,
      );
      await tester.tap(find.text('E-mail'));
      await tester.pumpAndSettle();
      expect(find.text('Ton adresse e-mail a été modifiée.'), findsNothing);
      changed = true;
      await tester.tap(find.text('Mot de passe'));
      await tester.pump();
      expect(find.text('Ton mot de passe a été modifié.'), findsOneWidget);
      expect((emailChanges, passwordChanges), (1, 1));
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a Google account: its address, nothing to change', (
      tester,
    ) async {
      await tall(tester);
      reset();
      await tester.pumpWidget(
        harness(
          d2(UserRole.student),
          overrides: [
            fakeBackendProvider.overrideWithValue(testBackend()),
            authRepositoryProvider.overrideWithValue(
              FakeAuthRepository(
                delay: Duration.zero,
                signedIn: const AuthUser(
                  id: FakeSeed.student,
                  email: 'yasmine@gmail.com',
                  hasPassword: false,
                ),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('yasmine@gmail.com'), findsOneWidget);
      expect(find.text('via Google'), findsOneWidget);
      expect(find.text('Mot de passe'), findsNothing);
      await tester.tap(find.text('E-mail'));
      await tester.pumpAndSettle();
      expect(emailChanges, 0);
    });

    testWidgets('« Modifier » offline → explained', (tester) async {
      await tall(tester);
      reset();
      editFailure = const NoConnectionException();
      await tester.pumpWidget(
        harness(d2(UserRole.student), overrides: signedInAs(FakeSeed.student)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pas de connexion'), findsOneWidget);
    });

    testWidgets('« Supprimer mon compte » → confirm → deleted, signed out', (
      tester,
    ) async {
      await tall(tester);
      reset();
      final backend = testBackend();
      final mine = (await backend.myApplications(FakeSeed.student)).length;
      expect(mine, greaterThan(0), reason: 'seed check');
      await tester.pumpWidget(
        harness(
          d2(UserRole.student),
          overrides: signedInAs(FakeSeed.student, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Supprimer mon compte'));
      await tester.tap(find.text('Supprimer mon compte'));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer ton compte ?'), findsOneWidget);
      await tester.tap(find.text('Oui, supprimer'));
      await tester.pumpAndSettle();
      expect(await backend.student(FakeSeed.student), isNull);
      expect(await backend.myApplications(FakeSeed.student), isEmpty);
      expect(signOuts, 1);
    });

    testWidgets('« Annuler » keeps the account', (tester) async {
      await tall(tester);
      reset();
      final backend = testBackend();
      await tester.pumpWidget(
        harness(
          d2(UserRole.student),
          overrides: signedInAs(FakeSeed.student, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Supprimer mon compte'));
      await tester.tap(find.text('Supprimer mon compte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(await backend.student(FakeSeed.student), isNotNull);
      expect(signOuts, 0);
    });

    testWidgets('deleting offline → explained, still signed in', (
      tester,
    ) async {
      await tall(tester);
      reset();
      final backend = testBackend(offline: true);
      await tester.pumpWidget(
        harness(
          d2(UserRole.student),
          overrides: signedInAs(FakeSeed.student, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      // The profile can't load either: the account's e-mail stands in
      // (and stays in « Compte »).
      expect(find.text('yasmine@example.com'), findsNWidgets(2));
      await tester.ensureVisible(find.text('Supprimer mon compte'));
      await tester.tap(find.text('Supprimer mon compte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, supprimer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pas de connexion'), findsOneWidget);
      expect(signOuts, 0);
      backend.offline = false;
      expect(await backend.student(FakeSeed.student), isNotNull);
    });

    testWidgets('no profile yet → the e-mail and « Profil à compléter »', (
      tester,
    ) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(
          d2(UserRole.student),
          overrides: signedInAs('fake-nouveau@example.com'),
        ),
      );
      await tester.pumpAndSettle();
      // In the card (no name yet) and in « Compte ».
      expect(find.text('nouveau@example.com'), findsNWidgets(2));
      expect(find.text('Profil à compléter'), findsOneWidget);
    });
  });

  group('D2 Réglages (employer)', () {
    screenGoldens(
      'd2_settings_employer',
      () => d2(UserRole.employer),
      overrides: () => signedInAs(FakeSeed.employer),
    );
    robustnessTests(
      'd2_settings_employer',
      () => d2(UserRole.employer),
      overrides: () => signedInAs(FakeSeed.employer),
    );

    testWidgets('the business and its number; no free slots', (tester) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(
          d2(UserRole.employer),
          overrides: signedInAs(FakeSeed.employer),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Café Ezzahra'), findsOneWidget);
      expect(find.text('+213 661 98 76 54'), findsOneWidget);
      expect(find.text('Mes disponibilités'), findsNothing);
    });

    testWidgets('deleting the account removes its posts', (tester) async {
      await tall(tester);
      reset();
      final backend = testBackend();
      expect(await backend.myPosts(FakeSeed.employer), isNotEmpty);
      await tester.pumpWidget(
        harness(
          d2(UserRole.employer),
          overrides: signedInAs(FakeSeed.employer, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Supprimer mon compte'));
      await tester.tap(find.text('Supprimer mon compte'));
      await tester.pumpAndSettle();
      expect(find.textContaining('annonces'), findsWidgets);
      await tester.tap(find.text('Oui, supprimer'));
      await tester.pumpAndSettle();
      expect(await backend.myPosts(FakeSeed.employer), isEmpty);
      expect(await backend.employer(FakeSeed.employer), isNull);
      expect(signOuts, 1);
    });
  });
}

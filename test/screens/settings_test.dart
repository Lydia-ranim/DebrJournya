import 'package:debrjournya/core/backend/errors.dart';
import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/features/auth/data/profile_repository.dart';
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
  Object? editFailure;

  void reset() {
    edits = languages = availability = signOuts = 0;
    editFailure = null;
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
  );

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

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
      // The profile can't load either: the account's e-mail stands in.
      expect(find.text('yasmine@example.com'), findsOneWidget);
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
      expect(find.text('nouveau@example.com'), findsOneWidget);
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

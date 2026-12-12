import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/core/matching/week_grid.dart';
import 'package:debrjournya/core/platform/launcher.dart';
import 'package:debrjournya/core/text/formatters.dart';
import 'package:debrjournya/features/applications/contact_screen.dart';
import 'package:debrjournya/features/applications/data/application_repository.dart';
import 'package:debrjournya/features/applications/domain/application.dart';
import 'package:debrjournya/features/applications/student/applied_screen.dart';
import 'package:debrjournya/features/applications/student/apply_screen.dart';
import 'package:debrjournya/features/applications/student/my_applications_screen.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/shell/student_shell.dart';
import 'package:debrjournya/core/widgets/bottom_action_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const student = FakeSeed.student;

/// Signed in, no profile.
const newStudent = 'fake-nouvelle@example.com';

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  final fr = lookupAppLocalizations(const Locale('fr'));

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('B9 Confirmer', () {
    Post? sent;
    Widget b9(String id) =>
        ApplyScreen(postId: id, onBack: () {}, onSent: (p) => sent = p);

    screenGoldens(
      'b9_confirm',
      () => b9('p1'),
      height: 1040,
      overrides: () => signedInAs(student),
    );
    robustnessTests(
      'b9_confirm',
      () => b9('p1'),
      overrides: () => signedInAs(student),
    );

    testWidgets('shows the profile and the free slots the post uses', (
      tester,
    ) async {
      await tall(tester);
      final post = (await testBackend().post(student, 'p1'))!;
      await tester.pumpWidget(
        harness(b9('p1'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ton profil'), findsOneWidget);
      expect(find.textContaining('Yasmine'), findsOneWidget);
      for (final day in Fmt.weekOrder) {
        for (final slot in DaySlot.values) {
          if (post.matchingCells & (1 << WeekGrid.cell(day, slot)) == 0) {
            continue;
          }
          final chip = fr.fmtDaySlot(
            Fmt.dayShort(fr, day),
            fr.fmtSlotInline(slot.name),
          );
          expect(find.text(chip), findsOneWidget, reason: chip);
        }
      }
    });

    testWidgets('a phone number in the message is refused before sending', (
      tester,
    ) async {
      await tall(tester);
      final backend = testBackend();
      sent = null;
      await tester.pumpWidget(
        harness(b9('p1'), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'Appelle-moi au 0661 23 45 67',
      );
      await tester.tap(find.text('Confirmer et envoyer'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Retire le numéro ou le lien : les contacts sont partagés après acceptation.',
        ),
        findsOneWidget,
      );
      expect(sent, isNull);
      final mine = await backend.myApplications(student);
      expect(mine.where((a) => a.postId == 'p1'), isEmpty);
    });

    // Seen on a phone: the refusal was half hidden behind the bottom button.
    testWidgets('the refusal is scrolled into view, above the button', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        harness(b9('p1'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'WhatsApp 06 61 23 45 67');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.tap(find.text('Confirmer et envoyer'));
      await tester.pumpAndSettle();
      final error = tester.getRect(
        find.text(
          'Retire le numéro ou le lien : les contacts sont partagés après acceptation.',
        ),
      );
      final button = tester.getRect(find.byType(BottomActionBar));
      expect(error.bottom, lessThanOrEqualTo(button.top));
    });

    testWidgets('« Confirmer et envoyer » sends the application', (
      tester,
    ) async {
      await tall(tester);
      final backend = testBackend();
      sent = null;
      await tester.pumpWidget(
        harness(b9('p1'), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Disponible le week-end.');
      await tester.tap(find.text('Confirmer et envoyer'));
      await tester.pumpAndSettle();
      expect(sent?.id, 'p1');
      final mine = await backend.myApplications(student);
      final app = mine.singleWhere((a) => a.postId == 'p1');
      expect(
        (app.status, app.message),
        (ApplicationStatus.sent, 'Disponible le week-end.'),
      );
    });

    testWidgets('a refusal from the server is explained', (tester) async {
      await tall(tester);
      sent = null;
      // Already applied to p3.
      await tester.pumpWidget(
        harness(b9('p3'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer et envoyer'));
      await tester.pumpAndSettle();
      expect(find.text('Tu as déjà postulé à cette offre.'), findsOneWidget);
      expect(sent, isNull);
    });

    testWidgets('offline → « Pas de connexion », nothing sent', (tester) async {
      await tall(tester);
      final backend = testBackend();
      sent = null;
      await tester.pumpWidget(
        harness(b9('p1'), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pumpAndSettle();
      backend.offline = true;
      await tester.tap(find.text('Confirmer et envoyer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Pas de connexion. Réessaie dans un instant.'),
        findsOneWidget,
      );
      expect(sent, isNull);
    });
  });

  group('B9 Candidature envoyée', () {
    var seeAll = 0, keepLooking = 0;
    Widget done() => AppliedScreen(
      employerName: 'Café Ezzahra',
      onSeeApplications: () => seeAll++,
      onKeepLooking: () => keepLooking++,
    );

    screenGoldens('b9_sent', done, height: 844);

    testWidgets('both ways out', (tester) async {
      await tester.pumpWidget(harness(done()));
      await tester.pump();
      expect(
        find.textContaining('Café Ezzahra a reçu ton profil'),
        findsOneWidget,
      );
      await tester.tap(find.text('Voir mes candidatures'));
      await tester.tap(find.text('Continuer à chercher'));
      expect((seeAll, keepLooking), (1, 1));
    });
  });

  group('B10 Mes candidatures', () {
    MyApplication? contactOf;
    MyApplication? opened;
    var browse = 0;
    Widget b10() => MyApplicationsScreen(
      onOpen: (a) => opened = a,
      onSeeContact: (a) => contactOf = a,
      onBrowse: () => browse++,
    );

    screenGoldens(
      'b10_applications',
      () => StudentShell(index: 1, onTab: (_) {}, child: b10()),
      height: 844,
      overrides: () => signedInAs(student),
    );
    robustnessTests(
      'b10_applications',
      b10,
      overrides: () => signedInAs(student),
    );

    testWidgets('« Actives » and « Passées » split the applications', (
      tester,
    ) async {
      await tall(tester);
      final mine = await testBackend().myApplications(student);
      final active = mine.where((a) => a.isActive).toList();
      final past = mine.where((a) => !a.isActive).toList();
      expect((active.length, past.length), (4, 1), reason: 'seed check');

      await tester.pumpWidget(harness(b10(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      expect(find.text('Actives (4)'), findsOneWidget);
      for (final a in active) {
        expect(find.text(a.title), findsOneWidget);
      }
      // An answer stays in « Actives » until the post's date is over.
      for (final status in ['Acceptée', 'Vue', 'Envoyée', 'Refusée']) {
        expect(find.text(status), findsOneWidget, reason: status);
      }
      // Answers first: accepted, seen, sent, declined.
      final tops = [
        for (final a in active)
          (a.status, tester.getTopLeft(find.text(a.title)).dy),
      ]..sort((x, y) => x.$2.compareTo(y.$2));
      expect(tops.map((t) => t.$1), [
        ApplicationStatus.accepted,
        ApplicationStatus.viewed,
        ApplicationStatus.sent,
        ApplicationStatus.declined,
      ]);

      await tester.tap(find.text('Passées (1)'));
      await tester.pumpAndSettle();
      expect(find.text(past.single.title), findsOneWidget);
      expect(find.text(active.first.title), findsNothing);

      await tester.tap(find.text(past.single.title));
      expect(opened?.id, past.single.id);
    });

    testWidgets('an accepted application → « Voir le contact »', (
      tester,
    ) async {
      await tall(tester);
      contactOf = null;
      await tester.pumpWidget(harness(b10(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voir le contact'));
      expect(contactOf?.status, ApplicationStatus.accepted);
    });

    testWidgets('offline: the list saved on the phone, with a banner', (
      tester,
    ) async {
      await tall(tester);
      final backend = testBackend();
      await tester.pumpWidget(
        harness(b10(), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pumpAndSettle();
      backend.offline = true;
      ProviderScope.containerOf(
        tester.element(find.byType(MyApplicationsScreen)),
      ).invalidate(myApplicationsProvider);
      await tester.pumpAndSettle();
      expect(
        find.text('Hors ligne : voici tes candidatures déjà chargées.'),
        findsOneWidget,
      );
      expect(find.text('Actives (4)'), findsOneWidget);
    });

    testWidgets('offline with nothing saved → « Pas de connexion »', (
      tester,
    ) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(
          b10(),
          overrides: signedInAs(student, backend: testBackend(offline: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pas de connexion'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('nothing yet → « Voir les offres »', (tester) async {
      await tall(tester);
      browse = 0;
      await tester.pumpWidget(
        harness(b10(), overrides: signedInAs(newStudent)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pas encore de candidature'), findsOneWidget);
      await tester.tap(find.text('Voir les offres'));
      expect(browse, 1);
    });
  });

  group('D3 Contact révélé (student)', () {
    final opened = <Uri>[];
    Widget d3(String app, String post) => ContactScreen(
      applicationId: app,
      postId: post,
      employerView: false,
      onBack: () {},
    );
    List<Override> withOpener(List<Override> o) => [
      ...o,
      urlOpenerProvider.overrideWithValue((uri) async {
        opened.add(uri);
        return true;
      }),
    ];

    screenGoldens(
      'd3_contact',
      () => d3('a4', 'p5'),
      height: 900,
      overrides: () => withOpener(signedInAs(student)),
    );
    robustnessTests(
      'd3_contact',
      () => d3('a4', 'p5'),
      overrides: () => withOpener(signedInAs(student)),
    );

    testWidgets('the employer’s number; WhatsApp and « Appeler » open it', (
      tester,
    ) async {
      await tall(tester);
      opened.clear();
      final contact = (await testBackend().contact(student, 'a4'))!;
      await tester.pumpWidget(
        harness(d3('a4', 'p5'), overrides: withOpener(signedInAs(student))),
      );
      await tester.pumpAndSettle();
      expect(find.text('Candidature acceptée !'), findsOneWidget);
      expect(find.text(Fmt.phone(contact.phone)), findsOneWidget);
      expect(find.text(contact.name), findsOneWidget);

      await tester.tap(find.text('WhatsApp'));
      await tester.tap(find.text('Appeler'));
      await tester.pumpAndSettle();
      final digits = contact.phone.substring(1);
      expect(opened, [
        Uri.parse('https://wa.me/$digits'),
        Uri.parse('tel:${contact.phone}'),
      ]);
    });

    testWidgets('not accepted → no number', (tester) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(d3('a5', 'p3'), overrides: withOpener(signedInAs(student))),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Le numéro n’est visible qu’après acceptation.'),
        findsOneWidget,
      );
      expect(find.text('WhatsApp'), findsNothing);
    });
  });
}

import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/core/text/direction.dart';
import 'package:debrjournya/core/text/formatters.dart';
import 'package:debrjournya/features/applications/contact_screen.dart';
import 'package:debrjournya/features/applications/domain/application.dart';
import 'package:debrjournya/features/applications/employer/applicant_screen.dart';
import 'package:debrjournya/features/applications/employer/applicants_screen.dart';
import 'package:debrjournya/features/shell/employer_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const employer = FakeSeed.employer;

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  final fr = lookupAppLocalizations(const Locale('fr'));

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Card titles (« Sara B. ») from top to bottom.
  List<String> namesInOrder(WidgetTester tester, List<Applicant> apps) {
    final names = {for (final a in apps) a.id: a.fullName.split(' ').first};
    final tops = <(String, double)>[
      for (final a in apps)
        (a.id, tester.getTopLeft(find.byKey(ValueKey('applicant-${a.id}'))).dy),
    ]..sort((x, y) => x.$2.compareTo(y.$2));
    return [for (final t in tops) names[t.$1]!];
  }

  group('C6 Candidats', () {
    Applicant? opened;
    Widget c6([String? postId]) => ApplicantsScreen(
      postId: postId,
      onBack: postId == null ? null : () {},
      onOpen: (a) => opened = a,
    );

    screenGoldens(
      'c6_candidates',
      () => c6('p1'),
      height: 1200,
      overrides: () => signedInAs(employer),
    );
    robustnessTests(
      'c6_candidates',
      () => c6('p1'),
      overrides: () => signedInAs(employer),
    );

    testWidgets('best match first, or the most recent first', (tester) async {
      await tall(tester);
      final all = await testBackend().applicants(employer);
      expect(all.length, greaterThan(2), reason: 'seed check');
      await tester.pumpWidget(
        harness(
          EmployerShell(index: 1, onTab: (_) {}, child: c6()),
          overrides: signedInAs(employer),
        ),
      );
      await tester.pumpAndSettle();
      int recent(Applicant a, Applicant b) {
        final t = b.createdAt.compareTo(a.createdAt);
        return t != 0 ? t : a.id.compareTo(b.id);
      }

      final byMatch = [...all]
        ..sort((a, b) {
          final m = b.match.compareTo(a.match);
          return m != 0 ? m : recent(a, b);
        });
      expect(namesInOrder(tester, all), [
        for (final a in byMatch) a.fullName.split(' ').first,
      ]);

      await tester.tap(find.text('Plus récents'));
      await tester.pumpAndSettle();
      final byDate = [...all]..sort(recent);
      expect(namesInOrder(tester, all), [
        for (final a in byDate) a.fullName.split(' ').first,
      ]);
    });

    testWidgets('« Nouveau » on the ones not opened yet', (tester) async {
      await tall(tester);
      final all = await testBackend().applicants(employer);
      final unseen = all.where((a) => a.status == ApplicationStatus.sent);
      await tester.pumpWidget(harness(c6(), overrides: signedInAs(employer)));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau'), findsNWidgets(unseen.length));
    });

    testWidgets('one post: its title and count; « Voir le profil complet »', (
      tester,
    ) async {
      await tall(tester);
      opened = null;
      final mine = await testBackend().applicants(employer, postId: 'p1');
      await tester.pumpWidget(
        harness(c6('p1'), overrides: signedInAs(employer)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          fr.c6PostCount(
            isolate('Serveur·se en café'),
            fr.c6Count(mine.length),
          ),
        ),
        findsOneWidget,
      );
      // When, at the start of its line: « Il y a 3 h ».
      expect(find.text(Fmt.upperFirst(fr.fmtAgoHours(3))), findsOneWidget);
      await tester.tap(find.text('Voir le profil complet').first);
      expect(mine.map((a) => a.id), contains(opened?.id));
    });

    testWidgets('a post without applications → empty state', (tester) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(c6('p9'), overrides: signedInAs(employer)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pas encore de candidat'), findsOneWidget);
    });

    testWidgets('offline → « Pas de connexion »', (tester) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(
          c6(),
          overrides: signedInAs(employer, backend: testBackend(offline: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pas de connexion'), findsOneWidget);
    });
  });

  group('C7 Détail du candidat', () {
    Applicant? accepted;
    Applicant? contactOf;
    Widget c7(String id) => ApplicantScreen(
      applicationId: id,
      onBack: () {},
      onAccepted: (a) => accepted = a,
      onSeeContact: (a) => contactOf = a,
    );

    Future<ApplicationStatus> statusOf(FakeBackend b, String id) async =>
        (await b.applicants(employer)).singleWhere((a) => a.id == id).status;

    screenGoldens(
      'c7_candidate',
      () => c7('a1'),
      height: 1060,
      overrides: () => signedInAs(employer),
    );
    robustnessTests(
      'c7_candidate',
      () => c7('a1'),
      overrides: () => signedInAs(employer),
    );

    testWidgets('opening it marks it « Vue »', (tester) async {
      await tall(tester);
      final backend = testBackend();
      expect(await statusOf(backend, 'a1'), ApplicationStatus.sent);
      await tester.pumpWidget(
        harness(c7('a1'), overrides: signedInAs(employer, backend: backend)),
      );
      await tester.pumpAndSettle();
      expect(await statusOf(backend, 'a1'), ApplicationStatus.viewed);
    });

    testWidgets('message, skills (the post’s ticked) and languages', (
      tester,
    ) async {
      await tall(tester);
      final a = (await testBackend().applicants(employer))
          .singleWhere((a) => a.id == 'a1');
      await tester.pumpWidget(
        harness(c7('a1'), overrides: signedInAs(employer)),
      );
      await tester.pumpAndSettle();
      expect(find.text(a.fullName), findsOneWidget);
      expect(find.text(fr.c7Quote(a.message)), findsOneWidget);
      expect(find.text('${a.match}%'), findsOneWidget);
      expect(
        find.textContaining(fr.c7For(isolate('Serveur·se en café'))),
        findsOneWidget,
      );
      expect(find.text('Anglais'), findsWidgets);
    });

    testWidgets('« Accepter » → confirm → accepted, then the contact', (
      tester,
    ) async {
      await tall(tester);
      accepted = null;
      final backend = testBackend();
      await tester.pumpWidget(
        harness(c7('a1'), overrides: signedInAs(employer, backend: backend)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();
      expect(find.text(fr.c7AcceptTitle('Sara Boudiaf')), findsOneWidget);
      await tester.tap(find.text('Oui, accepter'));
      await tester.pumpAndSettle();
      expect(await statusOf(backend, 'a1'), ApplicationStatus.accepted);
      expect(accepted?.id, 'a1');
    });

    testWidgets('« Refuser » → confirm → declined, no more buttons', (
      tester,
    ) async {
      await tall(tester);
      final backend = testBackend();
      await tester.pumpWidget(
        harness(c7('a2'), overrides: signedInAs(employer, backend: backend)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Refuser'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, refuser'));
      await tester.pumpAndSettle();
      expect(await statusOf(backend, 'a2'), ApplicationStatus.declined);
      expect(find.text('Accepter'), findsNothing);
      expect(find.text('Refusée'), findsWidgets);
    });

    testWidgets('a post already filled → explained, still pending', (
      tester,
    ) async {
      await tall(tester);
      final backend = testBackend();
      // Fill p1's two places with a2 and a new application from Yasmine.
      await backend.apply(FakeSeed.student, 'p1', '');
      await backend.decide(employer, 'a2', accept: true);
      final yasmine = (await backend.applicants(
        employer,
        postId: 'p1',
      )).singleWhere((a) => a.studentId == FakeSeed.student);
      await backend.decide(employer, yasmine.id, accept: true);

      await tester.pumpWidget(
        harness(c7('a1'), overrides: signedInAs(employer, backend: backend)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, accepter'));
      await tester.pumpAndSettle();
      expect(find.textContaining('pourvue ou fermée'), findsOneWidget);
      expect(await statusOf(backend, 'a1'), ApplicationStatus.viewed);
    });

    testWidgets('accepted → « Voir le contact »', (tester) async {
      await tall(tester);
      contactOf = null;
      await tester.pumpWidget(
        harness(c7('a7'), overrides: signedInAs(employer)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Accepter'), findsNothing);
      await tester.tap(find.text('Voir le contact'));
      expect(contactOf?.id, 'a7');
    });

    testWidgets('unknown → « n’existe plus »', (tester) async {
      await tester.pumpWidget(
        harness(c7('nope'), overrides: signedInAs(employer)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cette candidature n’existe plus.'), findsOneWidget);
    });
  });

  group('D3 Contact révélé (employer)', () {
    Widget d3() => ContactScreen(
      applicationId: 'a7',
      postId: 'p11',
      employerView: true,
      onBack: () {},
    );

    screenGoldens(
      'd3_contact_employer',
      d3,
      height: 900,
      overrides: () => signedInAs(employer),
    );

    testWidgets('the student’s name and number, no safety note', (
      tester,
    ) async {
      await tall(tester);
      final contact = (await testBackend().contact(employer, 'a7'))!;
      await tester.pumpWidget(harness(d3(), overrides: signedInAs(employer)));
      await tester.pumpAndSettle();
      expect(find.text(contact.name), findsOneWidget);
      expect(
        find.text('Contacte ${contact.name} pour convenir des détails.'),
        findsOneWidget,
      );
      expect(find.text('Ne paie jamais pour obtenir un job.'), findsNothing);
    });
  });
}

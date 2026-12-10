import 'package:debrjournya/core/backend/errors.dart';
import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/core/storage/preferences.dart';
import 'package:debrjournya/features/applications/data/application_repository.dart';
import 'package:debrjournya/features/applications/domain/application.dart'
    show Applicant;
import 'package:debrjournya/features/applications/employer/applicant_screen.dart';
import 'package:debrjournya/features/applications/student/apply_screen.dart';
import 'package:debrjournya/features/cv/applicant_cv_screen.dart';
import 'package:debrjournya/features/shell/student_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const student = FakeSeed.student;
const employer = FakeSeed.employer;

/// F6: « CV joint » on B9 and C7, and the count of new decisions on
/// « Candidatures ».
void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  final fr = lookupAppLocalizations(const Locale('fr'));

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<Applicant> applicationOf(FakeBackend b) async =>
      (await b.applicants(employer))
          .singleWhere((a) => a.studentId == student && a.postId == 'p1');

  group('fake backend', () {
    test('the joined CV is stored and shown to the employer', () async {
      final b = testBackend();
      await expectLater(
        b.apply(student, 'p1', '', cvLanguage: 'en'),
        throwsA(isA<ServerException>()),
      );
      await b.apply(student, 'p1', '', cvLanguage: 'ar');
      expect((await applicationOf(b)).cvLanguage, 'ar');
    });
  });

  group('B9 « CV joint »', () {
    Widget b9() => ApplyScreen(postId: 'p1', onBack: () {}, onSent: (_) {});

    Future<String?> send(WidgetTester tester, FakeBackend b) async {
      await tester.tap(find.text(fr.b9Send));
      await tester.pumpAndSettle();
      return (await tester.runAsync(() => applicationOf(b)))!.cvLanguage;
    }

    testWidgets('« CV par défaut » on: the CV is joined, in its language', (
      tester,
    ) async {
      await tall(tester);
      final b = testBackend();
      await tester.pumpWidget(
        harness(b9(), overrides: signedInAs(student, backend: b)),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.cvAttached.toUpperCase()), findsOneWidget);
      expect(find.text(fr.cvNameFr), findsOneWidget);
      expect(find.text(fr.b9CvText), findsOneWidget);
      expect(await send(tester, b), 'fr');
    });

    testWidgets('« Ne pas joindre de CV »: none sent', (tester) async {
      await tall(tester);
      final b = testBackend();
      await tester.pumpWidget(
        harness(b9(), overrides: signedInAs(student, backend: b)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('b9-no-cv')));
      await tester.pumpAndSettle();
      expect(await send(tester, b), isNull);
    });

    testWidgets('« CV par défaut » off: not joined unless chosen', (
      tester,
    ) async {
      await tall(tester);
      await resetPrefs({PrefKeys.cvAttach: false});
      final b = testBackend();
      await tester.pumpWidget(
        harness(b9(), overrides: signedInAs(student, backend: b)),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.b9CvTextPlain), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('b9-cv')));
      await tester.pumpAndSettle();
      expect(await send(tester, b), 'fr');
    });
  });

  group('C7 « CV joint »', () {
    testWidgets('« Voir » opens the CV, without phone or e-mail', (
      tester,
    ) async {
      await tall(tester);
      final b = testBackend();
      await b.apply(student, 'p1', '', cvLanguage: 'fr');
      final app = await applicationOf(b);
      Applicant? opened;
      await tester.pumpWidget(
        harness(
          ApplicantScreen(
            applicationId: app.id,
            onBack: () {},
            onAccepted: (_) {},
            onSeeContact: (_) {},
            onOpenCv: (a) => opened = a,
          ),
          overrides: signedInAs(employer, backend: b),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.cvNameFr), findsOneWidget);
      expect(find.text(fr.c7CvInfo), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('c7-cv')));
      expect(opened?.id, app.id);

      await tester.pumpWidget(
        harness(
          ApplicantCvScreen(applicationId: app.id, onBack: () {}),
          overrides: signedInAs(employer, backend: b),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.c7CvTitle(app.fullName)), findsOneWidget);
      expect(find.text(app.fullName), findsOneWidget);
      expect(find.textContaining('0661'), findsNothing);
      expect(find.textContaining('@'), findsNothing);
      // Nothing to fill in on the employer's side: empty parts are left out.
      expect(find.text(fr.cvEmptySection), findsNothing);
    });

    testWidgets('no CV joined: no card', (tester) async {
      await tall(tester);
      final b = testBackend();
      await b.apply(student, 'p1', '');
      final app = await applicationOf(b);
      await tester.pumpWidget(
        harness(
          ApplicantScreen(
            applicationId: app.id,
            onBack: () {},
            onAccepted: (_) {},
            onSeeContact: (_) {},
            onOpenCv: (_) {},
          ),
          overrides: signedInAs(employer, backend: b),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('c7-cv')), findsNothing);
    });
  });

  group('« Candidatures » badge', () {
    Widget shell(int index) => StudentShell(
      index: index,
      onTab: (_) {},
      child: const SizedBox.expand(),
    );

    testWidgets('a new decision is counted until the tab is opened', (
      tester,
    ) async {
      final b = testBackend();
      await b.apply(student, 'p1', '');
      await tester.pumpWidget(
        harness(shell(0), overrides: signedInAs(student, backend: b)),
      );
      await tester.pumpAndSettle();
      // The decisions made before are old news.
      expect(find.byKey(const ValueKey('nav-badge-1')), findsNothing);

      final app = await applicationOf(b);
      await b.decide(employer, app.id, accept: false);
      ProviderScope.containerOf(tester.element(find.byType(StudentShell)))
          .invalidate(myApplicationsProvider);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('nav-badge-1')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(fr.navApplicationsNew(1))),
        findsOneWidget,
      );

      await tester.pumpWidget(
        harness(shell(1), overrides: signedInAs(student, backend: b)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('nav-badge-1')), findsNothing);
      expect(testPrefs!.getString(PrefKeys.decisionsSeen), isNotNull);
    });
  });
}

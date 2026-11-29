import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/core/text/formatters.dart';
import 'package:debrjournya/core/widgets/app_button.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/posts/student/post_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const student = FakeSeed.student;

/// Signed in, but setup skipped: no profile yet.
const newStudent = 'fake-nouvelle@example.com';

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  final fr = lookupAppLocalizations(const Locale('fr'));

  Post? applied;
  var setupNeeded = 0;

  Widget details(String id, {Post? initial, Key? key}) => PostDetailsScreen(
    key: key,
    postId: id,
    initial: initial,
    onBack: () {},
    onApply: (p) => applied = p,
    onSetupNeeded: () => setupNeeded++,
  );

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// The button at the bottom: its label and whether it can be tapped.
  (String, bool) bottomButton(WidgetTester tester) {
    final b = tester.widget<AppButton>(find.byType(AppButton).last);
    return (b.label, b.onPressed != null);
  }

  group('B7 Détail d’une offre', () {
    screenGoldens(
      'b7_post',
      () => details('p1'),
      height: 1260,
      overrides: () => signedInAs(student),
    );
    robustnessTests(
      'b7_post',
      () => details('p1'),
      overrides: () => signedInAs(student),
    );

    testWidgets('« Ça colle à tes dispos » names the free slots the post '
        'uses', (tester) async {
      await tall(tester);
      final post = (await testBackend().post(student, 'p1'))!;
      expect(post.matchingCells, isNot(0), reason: 'seed check');

      await tester.pumpWidget(
        harness(details('p1'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ça colle à tes dispos'), findsOneWidget);
      expect(find.text(Fmt.freeSlots(fr, post.matchingCells)), findsOneWidget);
      expect(find.text('${post.match}%'), findsOneWidget);
      expect(find.text('Distance'), findsOneWidget);
      expect(bottomButton(tester), ('Postuler', true));
    });

    testWidgets('a post outside the free slots says so (a student who has '
        'none yet)', (tester) async {
      await tall(tester);
      final post = (await testBackend().post(newStudent, 'p1'))!;
      expect(post.matchingCells, 0, reason: 'seed check');
      await tester.pumpWidget(
        harness(details('p1'), overrides: signedInAs(newStudent)),
      );
      await tester.pumpAndSettle();
      expect(find.text('En dehors de tes dispos'), findsOneWidget);
      expect(find.text('Ça colle à tes dispos'), findsNothing);
      expect(bottomButton(tester), ('Postuler', true));
    });

    testWidgets('already applied → « Candidature envoyée », disabled', (
      tester,
    ) async {
      await tall(tester);
      final post = (await testBackend().post(student, 'p3'))!;
      expect(post.applied, isTrue, reason: 'seed check');
      await tester.pumpWidget(
        harness(details('p3'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      expect(bottomButton(tester), ('Candidature envoyée', false));
    });

    testWidgets('the card’s copy, offline: closed → « Annonce fermée », '
        'full → « Complet »', (tester) async {
      await tall(tester);
      final post = (await testBackend().post(student, 'p1'))!;
      final offline = signedInAs(student, backend: testBackend(offline: true));
      await tester.pumpWidget(
        harness(
          details('p1', initial: post.copyWith(status: PostStatus.closed)),
          overrides: offline,
        ),
      );
      await tester.pumpAndSettle();
      expect(bottomButton(tester), ('Annonce fermée', false));

      await tester.pumpWidget(
        harness(
          details(
            'p1',
            key: const ValueKey('full'),
            initial: post.copyWith(acceptedCount: post.places),
          ),
          overrides: offline,
        ),
      );
      await tester.pumpAndSettle();
      expect(bottomButton(tester), ('Complet', false));
    });

    testWidgets('a closed post the student never applied to is gone', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(details('p9'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cette offre n’est plus disponible.'), findsOneWidget);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('« Postuler » with a finished profile → apply', (tester) async {
      await tall(tester);
      applied = null;
      setupNeeded = 0;
      await tester.pumpWidget(
        harness(details('p1'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Postuler'));
      await tester.pumpAndSettle();
      expect(applied?.id, 'p1');
      expect(setupNeeded, 0);
    });

    testWidgets('« Postuler » before the profile is set up → setup first', (
      tester,
    ) async {
      await tall(tester);
      applied = null;
      setupNeeded = 0;
      await tester.pumpWidget(
        harness(details('p1'), overrides: signedInAs(newStudent)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Postuler'));
      await tester.pumpAndSettle();
      expect(setupNeeded, 1);
      expect(applied, isNull);
    });

    testWidgets('offline, the card’s copy still shows the post', (
      tester,
    ) async {
      await tall(tester);
      final post = (await testBackend().post(student, 'p1'))!;
      await tester.pumpWidget(
        harness(
          details('p1', initial: post),
          overrides: signedInAs(student, backend: testBackend(offline: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(post.title), findsOneWidget);
      expect(find.text(post.description), findsOneWidget);
    });

    testWidgets('offline without a copy → « Pas de connexion »', (
      tester,
    ) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(
          details('p1'),
          overrides: signedInAs(student, backend: testBackend(offline: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pas de connexion'), findsOneWidget);
    });

    testWidgets('an unknown post → « plus disponible »', (tester) async {
      await tester.pumpWidget(
        harness(details('nope'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cette offre n’est plus disponible.'), findsOneWidget);
    });

    testWidgets('in Arabic, French post text keeps its own direction', (
      tester,
    ) async {
      await tall(tester);
      final post = (await testBackend().post(student, 'p1'))!;
      await tester.pumpWidget(
        harness(
          details('p1'),
          locale: const Locale('ar'),
          overrides: signedInAs(student),
        ),
      );
      await tester.pumpAndSettle();
      for (final text in [post.title, post.description]) {
        expect(
          tester.widget<Text>(find.text(text)).textDirection,
          TextDirection.ltr,
        );
      }
    });
  });

  group('B8 Détail événement bénévolat', () {
    screenGoldens(
      'b8_event',
      () => details('p6'),
      height: 1180,
      overrides: () => signedInAs(student),
    );

    testWidgets('an unpaid event: what you gain, « Lieu », « Participer »', (
      tester,
    ) async {
      await tall(tester);
      final post = (await testBackend().post(student, 'p6'))!;
      expect((post.kind, post.paid), (PostKind.event, false));
      await tester.pumpWidget(
        harness(details('p6'), overrides: signedInAs(student)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Non rémunéré · Bénévolat'), findsOneWidget);
      expect(find.text('Ce que tu y gagnes'), findsOneWidget);
      expect(find.text('Lieu'), findsOneWidget);
      expect(find.text(post.address), findsOneWidget);
      expect(find.text('Distance'), findsNothing);
      expect(bottomButton(tester), ('Participer', true));
    });
  });
}

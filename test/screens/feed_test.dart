import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/storage/cache.dart';
import 'package:debrjournya/core/widgets/skeleton.dart';
import 'package:debrjournya/features/posts/data/post_repository.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/posts/student/feed_screen.dart';
import 'package:debrjournya/features/posts/student/post_card.dart';
import 'package:debrjournya/features/shell/student_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const student = FakeSeed.student;

/// A student without a profile: no free slots, so « Pour toi » is empty.
const newStudent = 'fake-nouvelle@example.com';

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  Post? opened;
  var editedAvailability = 0;

  Widget b4() => FeedScreen(
    onOpenPost: (p) => opened = p,
    onEditAvailability: () => editedAvailability++,
  );

  Widget home() => StudentShell(index: 0, onTab: (_) {}, child: b4());

  /// Titles of the cards on screen, top to bottom.
  List<String> titles(WidgetTester tester) => [
    for (final card in tester.widgetList<PostCard>(find.byType(PostCard)))
      card.post.title,
  ];

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('B4 Accueil', () {
    screenGoldens(
      'b4_feed',
      home,
      height: 1420,
      overrides: () => signedInAs(student),
    );
    robustnessTests('b4_feed', home, overrides: () => signedInAs(student));

    testWidgets('« Pour toi » shows only posts that fit the free slots, best '
        'match first; « Tout » shows every open post, newest first', (
      tester,
    ) async {
      await tall(tester);
      final backend = testBackend();
      final forYou = await backend.feed(
        student,
        const FeedQuery(kind: PostKind.mission),
      );
      final all = await backend.feed(
        student,
        const FeedQuery(kind: PostKind.mission, forYou: false),
      );
      expect(forYou.length, lessThan(all.length), reason: 'seed check');

      await tester.pumpWidget(
        harness(b4(), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pumpAndSettle();
      expect(titles(tester), [for (final p in forYou) p.title]);
      expect(find.text('${forYou.first.match}%'), findsOneWidget);

      await tester.tap(find.text('Tout').first);
      await tester.pumpAndSettle();
      expect(titles(tester), [for (final p in all) p.title]);
    });

    testWidgets('kinds, categories and search narrow the list', (tester) async {
      await tall(tester);
      await tester.pumpWidget(harness(b4(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tout').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Événements').first);
      await tester.pumpAndSettle();
      expect(titles(tester), contains('Bénévole, collecte de sang'));
      expect(titles(tester), isNot(contains('Serveur·se en café')));

      await tester.tap(find.text('Missions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Service'));
      await tester.pumpAndSettle();
      expect(titles(tester), contains('Serveur·se en café'));
      expect(
        titles(tester),
        isNot(
          contains(
            'Caissier·ère, boutique de '
            'vêtements',
          ),
        ),
      );

      await tester.tap(find.text('Tout').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'plonge');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(titles(tester), ['Plonge en soirée']);
    });

    testWidgets('no result → « Aucun résultat »; « Réinitialiser » clears the '
        'search and the category', (tester) async {
      await tall(tester);
      await tester.pumpWidget(harness(b4(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tout').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vente'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'graphiste');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Aucun résultat'), findsOneWidget);
      expect(find.textContaining('« graphiste »'), findsOneWidget);

      await tester.tap(find.text('Réinitialiser les filtres'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Aucun résultat'), findsNothing);
      expect(find.byType(PostCard), findsWidgets);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('nothing fits → « Rien pour l’instant »: edit the free slots, '
        'or see every post', (tester) async {
      await tall(tester);
      editedAvailability = 0;
      await tester.pumpWidget(harness(b4(), overrides: signedInAs(newStudent)));
      await tester.pumpAndSettle();
      expect(find.text('Rien pour l’instant'), findsOneWidget);

      await tester.tap(find.text('Modifier mes disponibilités'));
      expect(editedAvailability, 1);

      await tester.tap(find.text('Voir toutes les offres'));
      await tester.pumpAndSettle();
      expect(find.text('Rien pour l’instant'), findsNothing);
      expect(find.byType(PostCard), findsWidgets);
    });

    testWidgets('loading shows the skeleton', (tester) async {
      final backend = testBackend()..delay = const Duration(seconds: 1);
      await tester.pumpWidget(
        harness(b4(), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pump();
      expect(find.byType(SkeletonList), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SkeletonList), findsNothing);
      expect(find.byType(PostCard), findsWidgets);
    });

    testWidgets('offline without a saved feed → « Pas de connexion », then '
        '« Réessayer »', (tester) async {
      final backend = testBackend(offline: true);
      await tester.pumpWidget(
        harness(b4(), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pas de connexion'), findsOneWidget);

      backend.offline = false;
      await tester.ensureVisible(find.text('Réessayer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.byType(PostCard), findsWidgets);
    });

    // Seen on a phone: reopened offline, B4 said « Bonjour, » with no name.
    testWidgets('reopened offline: the greeting still has the first name', (
      tester,
    ) async {
      final cache = MemoryListCache();
      final backend = testBackend();
      await tester.pumpWidget(
        harness(
          b4(),
          overrides: [
            ...signedInAs(student, backend: backend),
            listCacheProvider.overrideWithValue(cache),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Yasmine'), findsOneWidget);

      // The app starts again, offline, with what it saved on the phone.
      backend.offline = true;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        harness(
          b4(),
          overrides: [
            ...signedInAs(student, backend: backend),
            listCacheProvider.overrideWithValue(cache),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Yasmine'), findsOneWidget);
    });

    testWidgets('offline with a saved feed → the saved posts and a banner', (
      tester,
    ) async {
      final backend = testBackend();
      await tester.pumpWidget(
        harness(b4(), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pumpAndSettle();
      final shown = titles(tester);
      expect(shown, isNotEmpty);

      backend.offline = true;
      ProviderScope.containerOf(tester.element(find.byType(FeedScreen)))
          .invalidate(feedProvider);
      await tester.pumpAndSettle();
      expect(
        find.text('Hors ligne : voici les dernières offres chargées.'),
        findsOneWidget,
      );
      expect(titles(tester), shown);
    });

    testWidgets('tapping a card opens its post', (tester) async {
      opened = null;
      await tester.pumpWidget(harness(b4(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      final first = tester.widget<PostCard>(find.byType(PostCard).first).post;
      await tester.ensureVisible(find.text('Voir').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voir').first);
      expect(opened?.id, first.id);
    });
  });
}

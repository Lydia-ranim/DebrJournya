import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/matching/schedule.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/posts/employer/my_posts_screen.dart';
import 'package:debrjournya/features/posts/employer/post_admin_screen.dart';
import 'package:debrjournya/features/posts/employer/post_published_screen.dart';
import 'package:debrjournya/features/shell/employer_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Amounts group thousands with no-break spaces (« 1 500 DA »).
const nbsp = '\u00a0';

const cafe = FakeSeed.employer;
const newEmployer = 'fake-nouveau@example.com';

/// A paid weekly mission at Batna, for posts created during a test.
PostDraft weekly(String title) => PostDraft(
  kind: PostKind.mission,
  title: title,
  category: PostCategory.service,
  paid: true,
  payAmount: 1000,
  payUnit: PayUnit.service,
  schedule: const Schedule.recurring(days: 96, start: 480, end: 840),
  communeId: FakeSeed.batna,
  address: 'Rue Larbi Ben M’hidi, Batna centre',
  places: 1,
  description: 'Renfort pour le service du week-end.',
);

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  Widget c4({VoidCallback? onNewPost, ValueChanged<String>? onOpenPost}) =>
      EmployerShell(
        index: 0,
        onTab: (_) {},
        child: MyPostsScreen(
          onNewPost: onNewPost ?? () {},
          onOpenPost: onOpenPost ?? (_) {},
        ),
      );

  group('C4 Mes annonces', () {
    screenGoldens('c4_my_posts', c4, overrides: () => signedInAs(cafe));
    robustnessTests('C4', c4, overrides: () => signedInAs(cafe));
    robustnessTests('C4 empty', c4, overrides: () => signedInAs(newEmployer));

    testWidgets('lists every post with its counts, newest first', (
      tester,
    ) async {
      // Tall enough for the four cards (the list builds what is visible).
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1400);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(c4(), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();

      expect(find.text('Café Ezzahra'), findsOneWidget);
      expect(find.text('Toutes (4)'), findsOneWidget);
      final titles = [
        'Serveur·se en café',
        'Plonge en soirée',
        'Renfort cuisine, soirée privée',
        'Barista du matin',
      ];
      final ys = [for (final t in titles) tester.getTopLeft(find.text(t)).dy];
      expect(ys, orderedEquals([...ys]..sort()));

      // Serveur·se: 2 applications, one not seen yet, 0 of 2 places.
      final serveur = find.ancestor(
        of: find.text('Serveur·se en café'),
        matching: find.byKey(const ValueKey('post-p1')),
      );
      Finder inCard(String text) =>
          find.descendant(of: serveur, matching: find.text(text));
      expect(inCard('Ouverte'), findsOneWidget);
      expect(inCard('Sam. & dim. · 8h–14h'), findsOneWidget);
      expect(inCard('2 candidats'), findsOneWidget);
      expect(inCard('1 nouvelle'), findsOneWidget);
      expect(inCard('0/2 pourvues'), findsOneWidget);

      expect(find.text('Pourvue'), findsOneWidget);
      expect(find.text('1/1 pourvues'), findsOneWidget);
      expect(find.text('Fermée'), findsOneWidget);
      expect(find.text('Aucun candidat'), findsOneWidget);
    });

    testWidgets('the filters keep one status', (tester) async {
      await tester.pumpWidget(harness(c4(), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Fermées'));
      await tester.pumpAndSettle();
      expect(find.text('Barista du matin'), findsOneWidget);
      expect(find.text('Serveur·se en café'), findsNothing);

      await tester.tap(find.text('Ouvertes'));
      await tester.pumpAndSettle();
      expect(find.text('Serveur·se en café'), findsOneWidget);
      expect(find.text('Plonge en soirée'), findsOneWidget);
      expect(find.text('Barista du matin'), findsNothing);

      await tester.tap(find.text('Pourvues'));
      await tester.pumpAndSettle();
      expect(find.text('Renfort cuisine, soirée privée'), findsOneWidget);
      expect(find.text('Plonge en soirée'), findsNothing);
    });

    testWidgets('a card opens its post; Publier starts a new one', (
      tester,
    ) async {
      String? opened;
      var started = 0;
      await tester.pumpWidget(
        harness(
          c4(onOpenPost: (id) => opened = id, onNewPost: () => started++),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plonge en soirée'));
      expect(opened, 'p4');
      await tester.tap(find.text('Publier'));
      expect(started, 1);
    });

    testWidgets('no post yet: an empty state that starts the first one', (
      tester,
    ) async {
      var started = 0;
      await tester.pumpWidget(
        harness(
          c4(onNewPost: () => started++),
          overrides: signedInAs(newEmployer),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pas encore d’annonce'), findsOneWidget);
      await tester.tap(find.text('Publier une annonce'));
      expect(started, 1);
    });

    testWidgets('3 open posts: Publier explains the limit instead', (
      tester,
    ) async {
      final backend = testBackend();
      await backend.createPost(cafe, weekly('Accueil du samedi'));
      var started = 0;
      await tester.pumpWidget(
        harness(
          c4(onNewPost: () => started++),
          overrides: signedInAs(cafe, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(started, 0);
      expect(find.textContaining('Tu as déjà 3 annonces ouvertes'), findsOne);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('offline: an error with a retry that loads once back', (
      tester,
    ) async {
      final backend = testBackend(offline: true);
      await tester.pumpWidget(
        harness(c4(), overrides: signedInAs(cafe, backend: backend)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pas de connexion'), findsOneWidget);
      backend.offline = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Serveur·se en café'), findsOneWidget);
    });
  });

  group('employer shell', () {
    testWidgets('four tabs; tapping one reports its index', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        harness(
          EmployerShell(
            index: 0,
            onTab: taps.add,
            child: const SizedBox.expand(),
          ),
        ),
      );
      for (final label in ['Annonces', 'Candidats', 'Alertes', 'Entreprise']) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.tap(find.text('Alertes'));
      await tester.tap(find.text('Entreprise'));
      expect(taps, [2, 3]);
    });
  });

  group('F Succès', () {
    Widget success({VoidCallback? onViewPost, VoidCallback? onHome}) =>
        PostPublishedScreen(
          onViewPost: onViewPost ?? () {},
          onHome: onHome ?? () {},
        );

    screenGoldens('f_post_published', success);
    robustnessTests('Succès', success);

    testWidgets('the two buttons', (tester) async {
      var viewed = 0, home = 0;
      await tester.pumpWidget(
        harness(success(onViewPost: () => viewed++, onHome: () => home++)),
      );
      expect(find.text('C’est fait !'), findsOneWidget);
      await tester.tap(find.text('Voir mon annonce'));
      await tester.tap(find.text('Retour à l’accueil'));
      expect((viewed, home), (1, 1));
    });
  });

  group('C5 Annonce', () {
    Widget c5(
      String id, {
      VoidCallback? onSeeCandidates,
      Future<bool> Function(Post)? onEdit,
    }) => PostAdminScreen(
      postId: id,
      onBack: () {},
      onSeeCandidates: onSeeCandidates ?? () {},
      onEdit: onEdit ?? (_) async => false,
    );

    testWidgets('« Modifier » opens the editor on this post; saved → notice', (
      tester,
    ) async {
      final edited = <String>[];
      await tester.pumpWidget(
        harness(
          c5(
            'p1',
            onEdit: (post) async {
              edited.add(post.title);
              return true;
            },
          ),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier'));
      await tester.pump();
      expect(edited, ['Serveur·se en café']);
      expect(find.text('Annonce mise à jour.'), findsOneWidget);
    });

    screenGoldens(
      'c5_post',
      () => c5('p1'),
      height: 900,
      overrides: () => signedInAs(cafe),
    );
    robustnessTests('C5', () => c5('p1'), overrides: () => signedInAs(cafe));

    testWidgets('shows the post, its stats and its tags', (tester) async {
      var candidates = 0;
      await tester.pumpWidget(
        harness(
          c5('p1', onSeeCandidates: () => candidates++),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Serveur·se en café'), findsOneWidget);
      expect(find.text('Ouverte'), findsOneWidget);
      expect(find.text('Mission'), findsOneWidget);
      expect(find.text('Sam. & dim. · 8h–14h'), findsOneWidget);
      expect(find.text('1${nbsp}500${nbsp}DA / service'), findsOneWidget);
      expect(find.text('candidatures'), findsOneWidget);
      expect(find.text('0/2'), findsOneWidget);
      expect(find.text('2 candidatures, dont 1 nouvelle'), findsOneWidget);
      for (final tag in ['Service', 'Caisse', 'Arabe', 'Français']) {
        expect(find.text(tag), findsOneWidget);
      }
      await tester.tap(find.text('Voir les candidats'));
      expect(candidates, 1);
    });

    testWidgets('Clôturer asks first, then closes the post', (tester) async {
      final backend = testBackend();
      await tester.pumpWidget(
        harness(c5('p1'), overrides: signedInAs(cafe, backend: backend)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Clôturer'));
      await tester.pumpAndSettle();
      expect(find.text('Clôturer cette annonce ?'), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('Ouverte'), findsOneWidget);

      await tester.tap(find.text('Clôturer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clôturer l’annonce'));
      await tester.pumpAndSettle();
      expect(find.text('Fermée'), findsOneWidget);
      expect(find.text('Clôturer'), findsNothing);
      final mine = await backend.myPosts(cafe);
      expect(mine.firstWhere((p) => p.id == 'p1').status, PostStatus.closed);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('in Arabic, French post text keeps its own direction', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          c5('p1'),
          locale: const Locale('ar'),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pump();
      TextDirection? dirOf(String text) =>
          tester.widget<Text>(find.textContaining(text)).textDirection;
      expect(dirOf('Renfort pour le service'), TextDirection.ltr);
      expect(dirOf('Serveur·se en café'), TextDirection.ltr);
    });

    testWidgets('a closed post has nothing to close', (tester) async {
      await tester.pumpWidget(harness(c5('p9'), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();
      expect(find.text('Fermée'), findsOneWidget);
      expect(find.text('Clôturer'), findsNothing);
    });

    testWidgets('an unknown post says so', (tester) async {
      await tester.pumpWidget(harness(c5('nope'), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();
      expect(find.text('Cette annonce n’existe plus.'), findsOneWidget);
    });

    testWidgets('closing offline keeps the post open with a banner', (
      tester,
    ) async {
      final backend = testBackend();
      await tester.pumpWidget(
        harness(c5('p1'), overrides: signedInAs(cafe, backend: backend)),
      );
      await tester.pumpAndSettle();
      backend.offline = true;
      await tester.tap(find.text('Clôturer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clôturer l’annonce'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pas de connexion'), findsOneWidget);
      expect(find.text('Ouverte'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}

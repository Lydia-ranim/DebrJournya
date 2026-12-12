import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/matching/schedule.dart';
import 'package:debrjournya/core/widgets/app_text_field.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/posts/employer/new_post_screen.dart';
import 'package:debrjournya/features/posts/employer/post_preview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Amounts group thousands with no-break spaces (« 1 500 DA »).
const nbsp = '\u00a0';

const cafe = FakeSeed.employer;

/// The C3 mockup's post: a weekend mission at Café Ezzahra.
const serveur = PostDraft(
  kind: PostKind.mission,
  title: 'Serveur·se en café',
  category: PostCategory.service,
  paid: true,
  payAmount: 1500,
  payUnit: PayUnit.service,
  schedule: Schedule.recurring(days: 96, start: 480, end: 840),
  communeId: FakeSeed.batna,
  address: 'Rue Larbi Ben M’hidi, Batna centre',
  places: 4,
  skills: ['service', 'cashier'],
  languages: ['ar', 'fr'],
  description:
      'Renfort pour le service du week-end : prise de commande, service en '
      'salle et en terrasse, encaissement simple. Repas offert.',
);

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  Widget c3({ValueChanged<PostDraft>? onPreview, PostDraft? initial}) =>
      NewPostScreen(
        onBack: () {},
        onPreview: onPreview ?? (_) {},
        initial: initial,
      );

  /// Taps « Aperçu » and returns what the form handed over (null if the
  /// form refused).
  Future<PostDraft?> preview(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Aperçu'));
    await tester.tap(find.text('Aperçu'));
    await tester.pumpAndSettle();
    return _lastPreview;
  }

  group('C3 Nouvelle annonce', () {
    screenGoldens(
      'c3_new_post',
      () => c3(initial: serveur),
      height: 1560,
      overrides: () => signedInAs(cafe),
    );
    robustnessTests(
      'C3',
      () => c3(initial: serveur),
      overrides: () => signedInAs(cafe),
    );
    robustnessTests('C3 empty', c3, overrides: () => signedInAs(cafe));

    for (final (box, option) in [
      ('Catégorie', find.text('Service · restauration')),
      ('Début', find.text('Annuler')),
    ]) {
      testWidgets('the keyboard stays away after choosing: $box', (
        tester,
      ) async {
        await tester.pumpWidget(harness(c3(), overrides: signedInAs(cafe)));
        await tester.pumpAndSettle();
        await tester.showKeyboard(textBoxOf('Titre'));
        await tester.pump();
        expect(tester.testTextInput.isVisible, isTrue);
        await tester.ensureVisible(selectBoxOf(box));
        await tester.tap(selectBoxOf(box));
        await tester.pumpAndSettle();
        await tester.tap(option.last);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse);
      });
    }

    testWidgets('« DA » keeps off the edge of its box', (tester) async {
      await tester.pumpWidget(harness(c3(), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();
      final box = find.ancestor(
        of: find.text('DA'),
        matching: find.byType(AppTextField),
      );
      expect(
        tester.getRect(box).right - tester.getRect(find.text('DA')).right,
        closeTo(16, 2),
      );
    });

    testWidgets('the address comes from the business profile', (tester) async {
      await tester.pumpWidget(harness(c3(), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Pré-remplie depuis ton profil.'));
      expect(find.text('Rue Larbi Ben M’hidi, Batna centre'), findsOneWidget);
    });

    testWidgets('Aperçu on an empty form lists what is missing', (
      tester,
    ) async {
      _lastPreview = null;
      await tester.pumpWidget(
        harness(
          c3(onPreview: (d) => _lastPreview = d),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pumpAndSettle();
      expect(await preview(tester), isNull);
      await tester.ensureVisible(find.text('Titre'));
      expect(
        find.text('Écris un titre (3 caractères au moins).'),
        findsOneWidget,
      );
      expect(find.text('Indique le montant.'), findsOneWidget);
      await tester.ensureVisible(find.text('Quand ?'));
      expect(find.text('Choisis au moins un jour.'), findsOneWidget);
      // The description is optional: no error under it.
      await tester.ensureVisible(find.text('Description (optionnelle)'));
      expect(find.textContaining('Décris'), findsNothing);
    });

    testWidgets('the end time must differ from the start', (tester) async {
      _lastPreview = null;
      const same = PostDraft(
        kind: PostKind.mission,
        title: 'Serveur·se en café',
        category: PostCategory.service,
        paid: true,
        payAmount: 1500,
        payUnit: PayUnit.service,
        schedule: Schedule.recurring(days: 96, start: 480, end: 480),
        communeId: FakeSeed.batna,
        address: 'Rue Larbi Ben M’hidi, Batna centre',
        places: 1,
        description: 'Renfort pour le service du week-end.',
      );
      await tester.pumpWidget(
        harness(
          c3(initial: same, onPreview: (d) => _lastPreview = d),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pumpAndSettle();
      expect(await preview(tester), isNull);
      expect(find.text('La fin doit être différente du début.'), findsOne);
    });

    testWidgets('a filled form hands its post to the preview', (tester) async {
      _lastPreview = null;
      await tester.pumpWidget(
        harness(
          c3(initial: serveur, onPreview: (d) => _lastPreview = d),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pumpAndSettle();
      final d = (await preview(tester))!;
      expect(d.kind, PostKind.mission);
      expect(d.title, 'Serveur·se en café');
      expect((d.paid, d.payAmount, d.payUnit), (true, 1500, PayUnit.service));
      expect(d.schedule.days, 96);
      expect((d.schedule.start, d.schedule.end), (480, 840));
      expect(d.places, 4);
      expect(d.skills, ['service', 'cashier']);
      expect(d.languages, ['ar', 'fr']);
      expect(d.communeId, FakeSeed.batna);
    });

    testWidgets('typing builds the post: title, amount, days, places', (
      tester,
    ) async {
      _lastPreview = null;
      const times = PostDraft(
        kind: PostKind.job,
        title: '',
        category: PostCategory.service,
        paid: true,
        payUnit: PayUnit.hour,
        schedule: Schedule.recurring(days: 0, start: 1080, end: 1200),
        communeId: FakeSeed.batna,
        address: 'Rue Larbi Ben M’hidi, Batna centre',
        places: 1,
        description: '',
      );
      await tester.pumpWidget(
        harness(
          c3(initial: times, onPreview: (d) => _lastPreview = d),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(textBoxOf('Titre'), 'Cours de maths');
      await tester.enterText(textBoxOf('Montant'), '1 200');
      await tester.ensureVisible(find.text('Mar'));
      await tester.tap(find.text('Mar'));
      await tester.tap(find.text('Jeu'));
      await tester.ensureVisible(find.byTooltip('Plus'));
      await tester.tap(find.byTooltip('Plus'));
      await tester.tap(find.byTooltip('Plus'));
      await tester.tap(find.byTooltip('Moins'));
      await tester.enterText(
        textBoxOf('Description (optionnelle)'),
        'Soutien en maths pour un élève de terminale.',
      );
      await tester.pump();
      final d = (await preview(tester))!;
      expect(d.title, 'Cours de maths');
      expect(d.payAmount, 1200);
      expect(d.schedule.days, 2 | 8);
      expect(d.places, 2);
    });

    testWidgets('places stay between 1 and 50', (tester) async {
      await tester.pumpWidget(harness(c3(), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Moins'));
      final less = find.ancestor(
        of: find.byTooltip('Moins'),
        matching: find.byType(IconButton),
      );
      expect(tester.widget<IconButton>(less).onPressed, isNull);
    });

    testWidgets('« Non rémunéré » is only for events', (tester) async {
      await tester.pumpWidget(harness(c3(), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Non rémunéré'));
      await tester.pumpAndSettle();
      expect(
        find.text('« Non rémunéré » est réservé aux événements (bénévolat).'),
        findsOneWidget,
      );
      expect(find.text('Montant'), findsOneWidget);

      await tester.tap(find.text('Événement'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Non rémunéré'));
      await tester.pumpAndSettle();
      expect(find.text('Montant'), findsNothing);
    });

    testWidgets('an unverified organiser cannot post unpaid events', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(c3(), overrides: signedInAs(FakeSeed.unverifiedEmployer)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Événement'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Non rémunéré'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('réservé aux organisateurs vérifiés'),
        findsOneWidget,
      );
      expect(find.text('Montant'), findsOneWidget);
    });

    testWidgets('a phone number in the description is refused', (tester) async {
      _lastPreview = null;
      await tester.pumpWidget(
        harness(
          c3(initial: serveur, onPreview: (d) => _lastPreview = d),
          overrides: signedInAs(cafe),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Description (optionnelle)'));
      await tester.enterText(
        textBoxOf('Description (optionnelle)'),
        'Appelle-moi au 0661 98 76 54 pour les détails.',
      );
      expect(await preview(tester), isNull);
      expect(
        find.textContaining('Pas de numéro, d’e-mail ni de lien ici'),
        findsOneWidget,
      );
    });
  });

  group('C3 Aperçu', () {
    Widget aper({
      PostDraft draft = serveur,
      ValueChanged<String>? onPublished,
      VoidCallback? onEdit,
    }) => PostPreviewScreen(
      draft: draft,
      onEdit: onEdit ?? () {},
      onPublished: onPublished ?? (_) {},
    );

    screenGoldens(
      'c3_preview',
      aper,
      height: 920,
      overrides: () => signedInAs(cafe),
    );
    robustnessTests('Aperçu', aper, overrides: () => signedInAs(cafe));

    testWidgets('shows the card, the summary and who is available', (
      tester,
    ) async {
      await tester.pumpWidget(harness(aper(), overrides: signedInAs(cafe)));
      await tester.pumpAndSettle();
      expect(find.text('Serveur·se en café'), findsOneWidget);
      expect(find.text('Café Ezzahra'), findsOneWidget);
      expect(find.text('1${nbsp}500${nbsp}DA / service'), findsNWidgets(2));
      expect(find.text('Sam. & dim. · 8h–14h'), findsNWidgets(2));
      expect(find.text('Service, Caisse'), findsOneWidget);
      expect(find.text('Arabe, Français'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      // Yasmine and Sara (Batna) are free on weekend mornings; Amine lives
      // in Fesdis, more than 10 km away.
      expect(find.textContaining('2 étudiants'), findsOneWidget);
    });

    testWidgets('Modifier goes back to the form', (tester) async {
      var edits = 0;
      await tester.pumpWidget(
        harness(aper(onEdit: () => edits++), overrides: signedInAs(cafe)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier').last);
      expect(edits, 1);
    });

    testWidgets('Publier creates the post', (tester) async {
      final backend = testBackend();
      String? id;
      await tester.pumpWidget(
        harness(
          aper(onPublished: (v) => id = v),
          overrides: signedInAs(cafe, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(id, isNotNull);
      final mine = await backend.myPosts(cafe);
      expect(mine.firstWhere((p) => p.id == id).title, 'Serveur·se en café');
    });

    testWidgets('the 3-post limit is explained, nothing is published', (
      tester,
    ) async {
      final backend = testBackend();
      await backend.createPost(cafe, serveur);
      String? id;
      await tester.pumpWidget(
        harness(
          aper(onPublished: (v) => id = v),
          overrides: signedInAs(cafe, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(id, isNull);
      expect(find.textContaining('Tu as déjà 3 annonces ouvertes'), findsOne);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('offline: a banner, then publishing works once back', (
      tester,
    ) async {
      final backend = testBackend();
      String? id;
      await tester.pumpWidget(
        harness(
          aper(onPublished: (v) => id = v),
          overrides: signedInAs(cafe, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      backend.offline = true;
      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(id, isNull);
      expect(find.textContaining('Pas de connexion'), findsOneWidget);
      backend.offline = false;
      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(id, isNotNull);
      await tester.pump(const Duration(seconds: 5));
    });
  });
  group('F4 Modifier l’annonce', () {
    Future<Post> serveurPost(WidgetTester tester, FakeBackend backend) async =>
        (await tester.runAsync(() => backend.myPosts(cafe)))!
            .firstWhere((p) => p.title == 'Serveur·se en café');

    testWidgets('filled in, type fixed, « Enregistrer » saves at once', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 1400);
      addTearDown(tester.view.reset);
      final backend = testBackend();
      final post = await serveurPost(tester, backend);
      var saved = 0;
      await tester.pumpWidget(
        harness(
          NewPostScreen(editing: post, onBack: () {}, onSaved: () => saved++),
          overrides: signedInAs(cafe, backend: backend),
        ),
      );
      await tester.pump();
      expect(find.text('Modifier l’annonce'), findsOneWidget);
      expect(find.text('Enregistrer'), findsOneWidget);
      expect(find.text('Aperçu'), findsNothing);
      expect(
        find.widgetWithText(AppTextField, 'Serveur·se en café'),
        findsOneWidget,
      );

      await tester.tap(find.text('Job'));
      await tester.pump();
      expect(
        find.text('Le type d’une annonce publiée ne change pas.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(AppTextField, 'Serveur·se en café'),
        'Serveur·se en terrasse',
      );
      await tester.tap(find.text('Enregistrer'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(saved, 1);
      final after = (await tester.runAsync(() => backend.post(cafe, post.id)))!;
      expect(after.title, 'Serveur·se en terrasse');
      expect(after.kind, PostKind.mission);
    });
  });
}

/// The last post handed to the preview by a C3 under test.
PostDraft? _lastPreview;

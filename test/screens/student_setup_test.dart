import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/matching/week_grid.dart';
import 'package:debrjournya/core/storage/preferences.dart';
import 'package:debrjournya/features/student/availability_screen.dart';
import 'package:debrjournya/features/student/domain/student_profile.dart';
import 'package:debrjournya/features/student/preferences_screen.dart';
import 'package:debrjournya/features/student/profile_screen.dart';
import 'package:debrjournya/features/student/skills_screen.dart';
import 'package:debrjournya/features/student/student_draft.dart';
import 'package:debrjournya/core/widgets/text_area.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// B1's sample student, as in the mockup.
final yasmine = StudentProfile(
  fullName: 'Yasmine Belkacem',
  university: 'batna2',
  field: 'cs',
  year: 'm1',
  communeId: FakeSeed.batna,
  phone: '+213661234567',
  languages: const {'ar', 'fr'},
  bio:
      'Étudiante en M1 info, sérieuse et souriante. '
      'Dispo surtout le week-end.',
  skills: const ['service', 'reception', 'excel', 'math', 'video'],
  workTypes: const {WorkType.partTime, WorkType.contract},
  availability: WeekGrid.fromMoments({DaySlot.morning, DaySlot.evening}),
);

class _SeededDraft extends StudentDraft {
  _SeededDraft(this.profile);

  final StudentProfile profile;

  @override
  StudentProfile build() => profile;
}

const newStudent = 'fake-nouveau@example.com';

List<Override> draftOf(StudentProfile? p, {FakeBackend? backend}) => [
  ...signedInAs(newStudent, backend: backend),
  if (p != null) studentDraftProvider.overrideWith(() => _SeededDraft(p)),
];

ProviderContainer containerOf(WidgetTester tester, Type screen) =>
    ProviderScope.containerOf(tester.element(find.byType(screen)));

Future<void> waitForNotice(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 5));

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  group('B1 profil', () {
    Widget b1({VoidCallback? onNext, VoidCallback? onSkip}) =>
        StudentProfileScreen(onNext: onNext ?? () {}, onSkip: onSkip ?? () {});

    screenGoldens(
      'b1_profile',
      b1,
      height: 1000,
      overrides: () => draftOf(yasmine),
    );
    robustnessTests('B1', b1, overrides: () => draftOf(yasmine));
    robustnessTests('B1 empty', b1, overrides: () => draftOf(null));

    // Seen on a phone: the app closed during B1 and what was typed was lost.
    testWidgets('what is typed goes into the draft at once', (tester) async {
      await tester.pumpWidget(harness(b1(), overrides: draftOf(null)));
      await tester.enterText(find.byType(TextField).first, 'Lina Benali');
      await tester.pump();
      final draft = containerOf(
        tester,
        StudentProfileScreen,
      ).read(studentDraftProvider);
      expect(draft.fullName, 'Lina Benali');
    });

    testWidgets('Continuer on an empty form lists what is missing', (
      tester,
    ) async {
      var next = 0;
      await tester.pumpWidget(
        harness(b1(onNext: () => next++), overrides: draftOf(null)),
      );
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(next, 0);
      expect(find.text('Écris ton prénom et ton nom.'), findsOneWidget);
      expect(
        find.text('Numéro invalide : 9 chiffres commençant par 5, 6 ou 7.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Ville'));
      expect(find.text('Choisis une option.'), findsNWidgets(4));
    });

    testWidgets('filling every field with the pickers moves on', (
      tester,
    ) async {
      var next = 0;
      await tester.pumpWidget(
        harness(b1(onNext: () => next++), overrides: draftOf(null)),
      );
      await tester.enterText(textBoxOf('Nom complet'), '  Amina Cherif ');
      await tester.enterText(textBoxOf('Téléphone'), '0770 12 34 56');

      Future<void> pick(String fieldLabel, String query, String option) async {
        await tester.ensureVisible(selectBoxOf(fieldLabel));
        await tester.tap(selectBoxOf(fieldLabel));
        await tester.pumpAndSettle();
        if (query.isNotEmpty) {
          await tester.enterText(find.byType(TextField).last, query);
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(option).last);
        await tester.pumpAndSettle();
      }

      await pick('Université', 'usthb', 'USTHB (Bab Ezzouar)');
      await pick('Filière', 'infor', 'Informatique');
      await pick('Année', '', 'Licence 3');
      await pick('Ville', 'bab ezz', 'Bab Ezzouar');
      await tester.ensureVisible(find.text('Anglais'));
      await tester.tap(find.text('Anglais'));
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(next, 1);
      final draft = containerOf(
        tester,
        StudentProfileScreen,
      ).read(studentDraftProvider);
      expect(draft.fullName, 'Amina Cherif');
      expect(draft.phone, '+213770123456');
      expect(draft.university, 'usthb');
      expect(draft.field, 'cs');
      expect(draft.year, 'l3');
      expect(testGeo.commune(draft.communeId)!.fr, 'Bab Ezzouar');
      expect(draft.languages, {'en'});
    });

    testWidgets('a picker opens without the keyboard; tapping the search '
        'box opens it and filters', (tester) async {
      await tester.pumpWidget(harness(b1(), overrides: draftOf(null)));
      await tester.tap(selectBoxOf('Filière'));
      await tester.pumpAndSettle();
      EditableText search() =>
          tester.widget<EditableText>(find.byType(EditableText).last);
      expect(search().focusNode.hasFocus, isFalse);

      await tester.tap(find.byType(EditableText).last);
      await tester.pump();
      expect(search().focusNode.hasFocus, isTrue);
      await tester.enterText(find.byType(TextField).last, 'infor');
      await tester.pump();
      expect(find.text('Informatique'), findsOneWidget);
      expect(find.text('Droit'), findsNothing);
    });

    testWidgets('a university that is not listed can be typed', (tester) async {
      await tester.pumpWidget(harness(b1(), overrides: draftOf(null)));
      await tester.tap(selectBoxOf('Université'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'École de Médéa');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter « École de Médéa »'));
      await tester.pumpAndSettle();
      expect(find.text('École de Médéa'), findsOneWidget);
    });

    testWidgets('a phone number in the bio is refused', (tester) async {
      var next = 0;
      await tester.pumpWidget(
        harness(
          b1(onNext: () => next++),
          overrides: draftOf(yasmine.copyWith(bio: '')),
        ),
      );
      await tester.enterText(
        textBoxOf('Bio courte'),
        'Appelle-moi : 0661 23 45 67',
      );
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(next, 0);
      expect(
        find.textContaining('Pas de numéro, d’e-mail ni de lien ici'),
        findsOneWidget,
      );
      expect(find.text('27 / 160 caractères'), findsNothing);
    });

    testWidgets('a French bio stays left-to-right in the Arabic app', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(b1(), overrides: draftOf(yasmine), locale: const Locale('ar')),
      );
      final bio = find.descendant(
        of: find.byType(TextArea),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(bio).textDirection, TextDirection.ltr);
      await tester.enterText(bio, 'طالبة في الماستر');
      await tester.pump();
      expect(tester.widget<EditableText>(bio).textDirection, TextDirection.rtl);
    });

    testWidgets('a saved number reads 0661 23 45 67, as typed', (tester) async {
      await tester.pumpWidget(harness(b1(), overrides: draftOf(yasmine)));
      expect(find.text('0661 23 45 67'), findsOneWidget);
    });

    testWidgets('« Plus tard » skips the setup', (tester) async {
      var skipped = 0;
      await tester.pumpWidget(
        harness(b1(onSkip: () => skipped++), overrides: draftOf(null)),
      );
      await tester.tap(find.text('Plus tard'));
      expect(skipped, 1);
    });
  });

  group('B2 compétences', () {
    Widget b2({VoidCallback? onNext}) =>
        StudentSkillsScreen(onNext: onNext ?? () {}, onBack: () {});

    screenGoldens(
      'b2_skills',
      b2,
      height: 900,
      overrides: () => draftOf(yasmine),
    );
    robustnessTests('B2', b2, overrides: () => draftOf(yasmine));

    testWidgets('a skill picked goes into the draft at once', (tester) async {
      await tester.pumpWidget(harness(b2(), overrides: draftOf(yasmine)));
      await tester.ensureVisible(find.text('Caisse'));
      await tester.tap(find.text('Caisse'));
      await tester.pump();
      final draft = containerOf(
        tester,
        StudentSkillsScreen,
      ).read(studentDraftProvider);
      expect(draft.skills, contains('cashier'));
    });

    testWidgets('ten skills at most; × removes one', (tester) async {
      await tester.pumpWidget(harness(b2(), overrides: draftOf(yasmine)));
      expect(find.text('5 / 10'), findsOneWidget);
      for (final s in [
        'Caisse',
        'Barista',
        'Plonge',
        'Hôte·sse',
        'Logistique',
      ]) {
        await tester.ensureVisible(find.text(s));
        await tester.tap(find.text(s));
        await tester.pump();
      }
      expect(find.text('10 / 10'), findsOneWidget);
      await tester.ensureVisible(find.text('Animation'));
      await tester.tap(find.text('Animation'));
      await tester.pump();
      expect(find.text('10 / 10'), findsOneWidget);
      expect(
        find.text(
          'Tu as déjà 10 compétences. Retires-en une pour en choisir une autre.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.bySemanticsLabel('Retirer Excel'));
      await tester.tap(find.bySemanticsLabel('Retirer Excel'));
      await tester.pump();
      expect(find.text('9 / 10'), findsOneWidget);
      await waitForNotice(tester);
    });

    testWidgets('search filters the lists', (tester) async {
      await tester.pumpWidget(harness(b2(), overrides: draftOf(yasmine)));
      await tester.enterText(textBoxOf('Rechercher une compétence'), 'phys');
      await tester.pump();
      expect(find.text('Physique'), findsOneWidget);
      expect(find.text('Barista'), findsNothing);
      await tester.enterText(
        textBoxOf('Rechercher une compétence'),
        'plomberie',
      );
      await tester.pump();
      expect(
        find.text(
          'Aucune compétence ne correspond. Ajoute la tienne ci-dessous.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a custom skill is checked, then kept', (tester) async {
      await tester.pumpWidget(
        harness(b2(), overrides: draftOf(yasmine.copyWith(skills: const []))),
      );
      await tester.ensureVisible(find.text('Ajouter ma propre compétence'));
      await tester.tap(find.text('Ajouter ma propre compétence'));
      await tester.pumpAndSettle();
      await tester.enterText(textBoxOf('Ta compétence'), 'insta @moi');
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Pas de numéro, d’e-mail ni de lien ici'),
        findsOneWidget,
      );
      await tester.enterText(textBoxOf('Ta compétence'), 'Photoshop');
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Retirer Photoshop'), findsOneWidget);
      await tester.tap(find.text('Continuer'));
      final draft = containerOf(
        tester,
        StudentSkillsScreen,
      ).read(studentDraftProvider);
      expect(draft.skills, ['~Photoshop']);
    });
  });

  group('B3 préférences', () {
    Widget b3({
      VoidCallback? onDone,
      Future<WeekGrid?> Function(WeekGrid)? onAdjust,
    }) => StudentPreferencesScreen(
      onBack: () {},
      onDone: onDone ?? () {},
      onAdjustDays: onAdjust ?? (g) async => null,
    );

    screenGoldens(
      'b3_preferences',
      b3,
      height: 1000,
      overrides: () => draftOf(yasmine),
    );
    robustnessTests('B3', b3, overrides: () => draftOf(yasmine));

    testWidgets('the summary follows the choices', (tester) async {
      await tester.pumpWidget(harness(b3(), overrides: draftOf(yasmine)));
      expect(
        find.textContaining('Temps partiel, Avec contrat · Matin, Soir'),
        findsOneWidget,
      );
      for (final moment in ['Soir', 'Nuit']) {
        await tester.ensureVisible(find.text(moment));
        await tester.tap(find.text(moment));
        await tester.pump();
      }
      expect(find.textContaining('· Matin, Nuit'), findsOneWidget);
    });

    testWidgets('« Terminer » saves the profile; nothing chosen → notice', (
      tester,
    ) async {
      final backend = testBackend();
      var done = 0;
      final empty = yasmine.copyWith(availability: const WeekGrid());
      await tester.pumpWidget(
        harness(
          b3(onDone: () => done++),
          overrides: draftOf(empty, backend: backend),
        ),
      );
      await tester.ensureVisible(find.text('Terminer et voir les offres'));
      await tester.tap(find.text('Terminer et voir les offres'));
      await tester.pump();
      expect(done, 0);
      expect(backend.calls, 0);

      await tester.ensureVisible(find.text('Après-midi'));
      await tester.tap(find.text('Après-midi'));
      await tester.ensureVisible(find.text('Terminer et voir les offres'));
      await tester.tap(find.text('Terminer et voir les offres'));
      await tester.pumpAndSettle();
      expect(done, 1);
      final saved = await backend.student(newStudent);
      expect(saved!.onboarded, isTrue);
      expect(saved.availability, WeekGrid.fromMoments({DaySlot.afternoon}));
      expect(saved.phone, '+213661234567');
      expect(testPrefs!.getBool(PrefKeys.profileReady), isTrue);
      await waitForNotice(tester);
    });

    testWidgets('offline: banner, nothing lost, button usable again', (
      tester,
    ) async {
      final backend = testBackend(offline: true);
      var done = 0;
      await tester.pumpWidget(
        harness(
          b3(onDone: () => done++),
          overrides: draftOf(yasmine, backend: backend),
        ),
      );
      await tester.ensureVisible(find.text('Terminer et voir les offres'));
      await tester.tap(find.text('Terminer et voir les offres'));
      await tester.pumpAndSettle();
      expect(done, 0);
      expect(find.textContaining('Pas de connexion'), findsOneWidget);
      backend.offline = false;
      await tester.tap(find.text('Terminer et voir les offres'));
      await tester.pumpAndSettle();
      expect(done, 1);
      await waitForNotice(tester);
    });

    testWidgets('« Ajuster jour par jour » takes the grid back', (
      tester,
    ) async {
      final custom = const WeekGrid().toggle(5, DaySlot.morning);
      await tester.pumpWidget(
        harness(b3(onAdjust: (g) async => custom), overrides: draftOf(yasmine)),
      );
      await tester.ensureVisible(find.text('Ajuster jour par jour'));
      await tester.tap(find.text('Ajuster jour par jour'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('horaires ajustés jour par jour'),
        findsOneWidget,
      );
    });
  });

  group('Mes disponibilités', () {
    final grid = WeekGrid.fromMoments({DaySlot.morning, DaySlot.evening});

    screenGoldens(
      'availability',
      () => AvailabilityScreen(initial: grid, onBack: () {}, onPicked: (_) {}),
      overrides: () => draftOf(null),
    );
    robustnessTests(
      'Availability',
      () => AvailabilityScreen(initial: grid, onBack: () {}, onPicked: (_) {}),
      overrides: () => draftOf(null),
    );

    testWidgets('editing a draft grid hands it back', (tester) async {
      WeekGrid? picked;
      await tester.pumpWidget(
        harness(
          AvailabilityScreen(
            initial: grid,
            onBack: () {},
            onPicked: (g) => picked = g,
          ),
          overrides: draftOf(null),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Sam, Après-midi'));
      await tester.tap(find.bySemanticsLabel('Sam, Matin'));
      await tester.tap(find.text('Enregistrer'));
      expect(picked!.has(5, DaySlot.afternoon), isTrue);
      expect(picked!.has(5, DaySlot.morning), isFalse);
      expect(picked!.has(6, DaySlot.morning), isTrue);
    });

    testWidgets('editing the saved profile saves it', (tester) async {
      final backend = testBackend();
      var saved = 0;
      await tester.pumpWidget(
        harness(
          AvailabilityScreen(onBack: () {}, onSaved: () => saved++),
          overrides: signedInAs(FakeSeed.student, backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Lun, Nuit'));
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(saved, 1);
      final p = await backend.student(FakeSeed.student);
      expect(p!.availability.has(0, DaySlot.night), isTrue);
    });
  });
}

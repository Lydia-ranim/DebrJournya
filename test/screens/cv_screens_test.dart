import 'dart:convert';
import 'dart:typed_data';

import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/core/storage/cache.dart';
import 'package:debrjournya/core/storage/preferences.dart';
import 'package:debrjournya/features/cv/cv_edit_screen.dart';
import 'package:debrjournya/features/cv/cv_export_screen.dart';
import 'package:debrjournya/features/cv/cv_pdf.dart';
import 'package:debrjournya/features/cv/cv_screen.dart';
import 'package:debrjournya/features/cv/cv_widgets.dart';
import 'package:debrjournya/features/cv/data/cv_pdf_maker.dart';
import 'package:debrjournya/features/cv/data/file_sharer.dart';
import 'package:debrjournya/features/cv/domain/cv.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const student = FakeSeed.student;

/// Signed in, no profile.
const newStudent = 'fake-nouvelle@example.com';

class _Sharer implements FileSharer {
  final shared = <(int, String)>[];

  @override
  Future<void> sharePdf(Uint8List bytes, String fileName) async {
    shared.add((bytes.length, fileName));
  }
}

void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  final fr = lookupAppLocalizations(const Locale('fr'));

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// A quick PDF: 1 page, 184 Ko.
  Future<CvPdf> quickPdf(CvContent cv) async =>
      (bytes: Uint8List(184 * 1024), pages: 1);

  List<Override> e4Overrides({
    CvPdfMaker maker = _noMaker,
    FileSharer? sharer,
  }) => [
    ...signedInAs(student),
    cvPdfMakerProvider.overrideWithValue(
      identical(maker, _noMaker) ? quickPdf : maker,
    ),
    fileSharerProvider.overrideWithValue(sharer ?? _Sharer()),
  ];

  group('E1 Mon CV', () {
    final opened = <CvSection?>[];
    var setups = 0;
    Widget e1() => CvScreen(
      onOpen: opened.add,
      onEditProfile: () async {},
      onSetup: () => setups++,
    );

    setUp(() {
      opened.clear();
      setups = 0;
    });

    screenGoldens(
      'e1_cv',
      e1,
      height: 900,
      overrides: () => signedInAs(student),
    );
    robustnessTests('e1_cv', e1, overrides: () => signedInAs(student));

    testWidgets('shows how complete the CV is and what is missing', (
      tester,
    ) async {
      await tall(tester);
      await tester.pumpWidget(harness(e1(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      expect(find.text(fr.cvTitle), findsWidgets);
      expect(find.text(fr.cvItemPersonal), findsOneWidget);
      expect(find.text(fr.cvItemInterests), findsOneWidget);
      // Interests are empty: « Ajouter » opens E3 on them.
      await tester.tap(find.text(fr.cvAdd).last);
      expect(opened.last, CvSection.interests);
      await tester.tap(find.byKey(const ValueKey('cv-create')));
      expect(opened.last, isNull);
    });

    testWidgets('interests filled: the ring goes up', (tester) async {
      await tall(tester);
      await tester.pumpWidget(harness(e1(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      final before = tester.widget<CvRing>(find.byType(CvRing)).percent;

      await resetPrefs({
        PrefKeys.cvExtras: jsonEncode(
          const CvExtras(interests: 'Permis B').toJson(),
        ),
      });
      await tester.pumpWidget(harness(e1(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      final after = tester.widget<CvRing>(find.byType(CvRing)).percent;
      expect(after, before + 20);
    });

    // Seen on a phone: offline, E1 stayed on « Chargement » with no way out.
    testWidgets('offline with nothing saved: « Pas de connexion », then '
        '« Réessayer »', (tester) async {
      await tall(tester);
      final backend = testBackend(offline: true);
      await tester.pumpWidget(
        harness(e1(), overrides: signedInAs(student, backend: backend)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(fr.offlineTitle), findsOneWidget);

      backend.offline = false;
      await tester.tap(find.text(fr.commonRetry));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CvRing), findsOneWidget);
    });

    testWidgets('reopened offline: the CV opens from what was saved', (
      tester,
    ) async {
      await tall(tester);
      final cache = MemoryListCache();
      final backend = testBackend();
      List<Override> overrides() => [
        ...signedInAs(student, backend: backend),
        listCacheProvider.overrideWithValue(cache),
      ];
      await tester.pumpWidget(harness(e1(), overrides: overrides()));
      await tester.pumpAndSettle();
      expect(find.byType(CvRing), findsOneWidget);

      backend.offline = true;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(harness(e1(), overrides: overrides()));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CvRing), findsOneWidget);
    });

    testWidgets('no profile yet: asks to complete it', (tester) async {
      await tester.pumpWidget(harness(e1(), overrides: signedInAs(newStudent)));
      await tester.pumpAndSettle();
      expect(find.text(fr.cvNeedsProfile), findsOneWidget);
      await tester.tap(find.text(fr.cvCompleteProfile));
      expect(setups, 1);
    });
  });

  group('E3 Aperçu du CV', () {
    var exports = 0;
    var profileEdits = 0;
    Widget e3({CvSection? initial}) => CvEditScreen(
      initial: initial,
      onBack: () {},
      onExport: () => exports++,
      onEditProfile: () async => profileEdits++,
    );

    setUp(() {
      exports = 0;
      profileEdits = 0;
    });

    screenGoldens(
      'e3_cv_edit',
      e3,
      height: 960,
      overrides: () => signedInAs(student),
    );
    robustnessTests('e3_cv_edit', e3, overrides: () => signedInAs(student));

    testWidgets('the summary is edited and kept on the phone', (tester) async {
      await tall(tester);
      await tester.pumpWidget(harness(e3(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.cvSectionProfile.toUpperCase()));
      await tester.pumpAndSettle();
      await tester.enterText(
        textBoxOf(fr.cvEditSummary),
        'Motivée et ponctuelle.',
      );
      await tester.tap(find.byKey(const ValueKey('cv-sheet-save')));
      await tester.pumpAndSettle();
      expect(find.text('Motivée et ponctuelle.'), findsOneWidget);
      final saved = CvExtras.fromJson(
        jsonDecode(testPrefs!.getString(PrefKeys.cvExtras)!)
            as Map<String, dynamic>,
      );
      expect(saved.summary, 'Motivée et ponctuelle.');
    });

    testWidgets('an experience added by hand shows on the CV', (tester) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(
          e3(initial: CvSection.experience),
          overrides: signedInAs(student),
        ),
      );
      await tester.pumpAndSettle();
      // No title: refused.
      await tester.tap(find.byKey(const ValueKey('cv-exp-add')));
      await tester.pumpAndSettle();
      expect(find.text(fr.commonPickRequired), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('cv-exp-title')),
          matching: find.byType(EditableText),
        ),
        'Soutien scolaire',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('cv-exp-period')),
          matching: find.byType(EditableText),
        ),
        '2024 – 2026',
      );
      await tester.tap(find.byKey(const ValueKey('cv-exp-add')));
      await tester.pumpAndSettle();
      // Listed in the sheet, then on the CV once it is closed.
      expect(find.text('Soutien scolaire'), findsWidgets);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Soutien scolaire'), findsOneWidget);
      expect(find.textContaining('2024 – 2026'), findsOneWidget);
    });

    testWidgets('the CV can be switched to Arabic', (tester) async {
      await tall(tester);
      await tester.pumpWidget(harness(e3(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      final ar = lookupAppLocalizations(const Locale('ar'));
      expect(find.text(ar.cvSectionEducation), findsNothing);
      await tester.tap(find.byKey(const ValueKey('cv-language')));
      await tester.pumpAndSettle();
      expect(find.text(ar.cvSectionEducation), findsOneWidget);
    });

    testWidgets('name and school open the profile; « Exporter » E4', (
      tester,
    ) async {
      await tall(tester);
      await tester.pumpWidget(harness(e3(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.cvSectionEducation.toUpperCase()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cv-open-profile')));
      await tester.pumpAndSettle();
      expect(profileEdits, 1);
      await tester.tap(find.byKey(const ValueKey('cv-export')));
      expect(exports, 1);
    });
  });

  group('E4 Export', () {
    Widget e4() => CvExportScreen(onBack: () {});

    screenGoldens('e4_cv_export', e4, overrides: e4Overrides);
    robustnessTests('e4_cv_export', e4, overrides: e4Overrides);

    testWidgets('the PDF is made and shared', (tester) async {
      await tall(tester);
      final sharer = _Sharer();
      await tester.pumpWidget(
        harness(e4(), overrides: e4Overrides(sharer: sharer)),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.cvReady), findsOneWidget);
      expect(find.textContaining('1 page · 184 Ko'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cv-share')));
      await tester.pumpAndSettle();
      expect(sharer.shared.single.$1, 184 * 1024);
      expect(sharer.shared.single.$2, endsWith('.pdf'));
    });

    testWidgets('« CV par défaut » is saved', (tester) async {
      await tall(tester);
      await tester.pumpWidget(harness(e4(), overrides: e4Overrides()));
      await tester.pumpAndSettle();
      expect(testPrefs!.getBool(PrefKeys.cvAttach), isNull);
      await tester.tap(find.byKey(const ValueKey('cv-default')));
      await tester.pumpAndSettle();
      expect(testPrefs!.getBool(PrefKeys.cvAttach), isFalse);
    });

    testWidgets('a failed PDF can be made again', (tester) async {
      await tall(tester);
      var calls = 0;
      Future<CvPdf> flaky(CvContent cv) async {
        if (calls++ == 0) throw StateError('no fonts');
        return quickPdf(cv);
      }

      await tester.pumpWidget(
        harness(e4(), overrides: e4Overrides(maker: flaky)),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.cvFailed), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cv-retry')));
      await tester.pumpAndSettle();
      expect(find.text(fr.cvReady), findsOneWidget);
    });
  });
}

Future<CvPdf> _noMaker(CvContent cv) => throw UnimplementedError();

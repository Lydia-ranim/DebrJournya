import 'dart:typed_data';

import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/features/applications/student/apply_screen.dart';
import 'package:debrjournya/features/cv/applicant_cv_screen.dart';
import 'package:debrjournya/features/cv/cv_screen.dart';
import 'package:debrjournya/features/cv/data/cv_file_repository.dart';
import 'package:debrjournya/features/cv/data/file_sharer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const student = FakeSeed.student;
const employer = FakeSeed.employer;

Uint8List pdf() => Uint8List(64)..setAll(0, '%PDF-1.7'.codeUnits);

class _Picker implements PdfPicker {
  _Picker(this.file);

  final PickedFile? file;

  @override
  Future<PickedFile?> pick() async => file;
}

class _Sharer implements FileSharer {
  final shared = <String>[];

  @override
  Future<void> sharePdf(Uint8List bytes, String fileName) async =>
      shared.add(fileName);
}

/// « CV importé »: E1's card, B9's third option and the employer's view.
void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  final fr = lookupAppLocalizations(const Locale('fr'));

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('E1 « Ton propre CV »', () {
    Widget e1() =>
        CvScreen(onOpen: (_) {}, onEditProfile: () async {}, onSetup: () {});

    testWidgets('imports a PDF, then removes it', (tester) async {
      await tall(tester);
      final b = testBackend();
      await tester.pumpWidget(
        harness(
          e1(),
          overrides: [
            ...signedInAs(student, backend: b),
            pdfPickerProvider.overrideWithValue(
              _Picker((name: 'CV Yasmine.pdf', bytes: pdf())),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.cvFileSection.toUpperCase()), findsOneWidget);
      expect(find.text(fr.cvFileEmptyTitle), findsOneWidget);
      expect(find.text(fr.cvFileWarning), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cv-file-upload')));
      await tester.pumpAndSettle();
      expect(find.text('CV Yasmine.pdf'), findsOneWidget);
      expect(find.text(fr.cvFileUploaded), findsOneWidget);
      expect(
        await tester.runAsync(() => b.cvFileName(student)),
        'CV Yasmine.pdf',
      );
      await tester.tap(find.byKey(const ValueKey('cv-file-remove')));
      await tester.pumpAndSettle();
      expect(find.text(fr.cvFileEmptyTitle), findsOneWidget);
      expect(await tester.runAsync(() => b.cvFileName(student)), isNull);
    });

    testWidgets('a file that is not a PDF is refused', (tester) async {
      await tall(tester);
      final b = testBackend();
      await tester.pumpWidget(
        harness(
          e1(),
          overrides: [
            ...signedInAs(student, backend: b),
            pdfPickerProvider.overrideWithValue(
              _Picker((
                name: 'cv.pdf',
                bytes: Uint8List.fromList([1, 2, 3, 4]),
              )),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cv-file-upload')));
      await tester.pumpAndSettle();
      expect(find.text(fr.cvFileNotPdf), findsOneWidget);
      expect(await tester.runAsync(() => b.cvFileName(student)), isNull);
    });

    testWidgets('cancelling the picker changes nothing', (tester) async {
      await tall(tester);
      await tester.pumpWidget(
        harness(
          e1(),
          overrides: [
            ...signedInAs(student),
            pdfPickerProvider.overrideWithValue(_Picker(null)),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cv-file-upload')));
      await tester.pumpAndSettle();
      expect(find.text(fr.cvFileEmptyTitle), findsOneWidget);
    });
  });

  group('B9 « Mon CV importé »', () {
    Widget b9() => ApplyScreen(postId: 'p1', onBack: () {}, onSent: (_) {});

    testWidgets('hidden without a file', (tester) async {
      await tall(tester);
      await tester.pumpWidget(harness(b9(), overrides: signedInAs(student)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('b9-cv-file')), findsNothing);
    });

    testWidgets('chosen, the uploaded PDF is joined instead', (tester) async {
      await tall(tester);
      final b = testBackend();
      await b.uploadCvFile(student, 'Mon CV.pdf', pdf());
      await tester.pumpWidget(
        harness(b9(), overrides: signedInAs(student, backend: b)),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.b9CvFileTitle), findsOneWidget);
      expect(find.text(fr.b9CvFileText('Mon CV.pdf')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('b9-cv-file')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.b9Send));
      await tester.pumpAndSettle();
      final a = (await tester.runAsync(() => b.applicants(employer)))!
          .singleWhere((x) => x.studentId == student && x.postId == 'p1');
      expect(a.cvFile, isTrue);
      expect(a.cvLanguage, isNull);
    });
  });

  group('C7 → CV importé', () {
    testWidgets('the employer opens the PDF in the system sheet', (
      tester,
    ) async {
      await tall(tester);
      final b = testBackend();
      await b.uploadCvFile(student, 'cv.pdf', pdf());
      await b.apply(student, 'p1', '', cvFile: true);
      final app = (await b.applicants(employer))
          .singleWhere((x) => x.studentId == student && x.postId == 'p1');
      final sharer = _Sharer();
      await tester.pumpWidget(
        harness(
          ApplicantCvScreen(applicationId: app.id, onBack: () {}),
          overrides: [
            ...signedInAs(employer, backend: b),
            fileSharerProvider.overrideWithValue(sharer),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(fr.cvNameFile), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('c7-cv-file-open')));
      await tester.pumpAndSettle();
      expect(sharer.shared, [fr.cvFileShareName('Yasmine Belkacem')]);
    });
  });
}

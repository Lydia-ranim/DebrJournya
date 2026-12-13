import 'dart:typed_data';

import 'package:debrjournya/core/backend/errors.dart';
import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/backend/fake_store.dart';
import 'package:debrjournya/features/cv/data/cv_file_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../helpers.dart';

const student = FakeSeed.student;
const employer = FakeSeed.employer;

/// A tiny file that starts like a PDF.
Uint8List pdf([int size = 64]) =>
    Uint8List(size)..setAll(0, '%PDF-1.7'.codeUnits);

/// « CV importé »: the student's own PDF, joined instead of the drawn CV
/// (same rules as the `cvs` bucket and `applications.cv_file` in SQL).
void main() {
  test('only a PDF of at most 5 MB is accepted', () async {
    final b = testBackend();
    await expectLater(
      b.uploadCvFile(student, 'cv.docx', Uint8List.fromList([1, 2, 3, 4, 5])),
      throwsA(isA<CvFileNotPdfException>()),
    );
    await expectLater(
      b.uploadCvFile(
        student,
        'big.pdf',
        pdf(CvFileTooBigException.maxBytes + 1),
      ),
      throwsA(isA<CvFileTooBigException>()),
    );
    expect(
      () => checkCvFile(pdf(CvFileTooBigException.maxBytes + 1)),
      throwsA(isA<CvFileTooBigException>()),
    );
    expect(await b.cvFileName(student), isNull);
    await b.uploadCvFile(student, 'Mon CV.pdf', pdf());
    expect(await b.cvFileName(student), 'Mon CV.pdf');
  });

  test('employers may not upload one', () async {
    await expectLater(
      testBackend().uploadCvFile(employer, 'cv.pdf', pdf()),
      throwsA(isA<ProfileIncompleteException>()),
    );
  });

  test('joined to an application, only that employer can read it', () async {
    final b = testBackend();
    await expectLater(
      b.apply(student, 'p1', '', cvFile: true),
      throwsA(isA<ServerException>()), // no file yet
    );
    await b.uploadCvFile(student, 'cv.pdf', pdf());
    await expectLater(
      b.apply(student, 'p1', '', cvFile: true, cvLanguage: 'fr'),
      throwsA(isA<ServerException>()), // one CV or the other
    );
    expect(await b.downloadCvFile(employer, student), isNull);
    await b.apply(student, 'p1', '', cvFile: true);
    final a = (await b.applicants(employer))
        .singleWhere((x) => x.studentId == student && x.postId == 'p1');
    expect(a.cvFile, isTrue);
    expect(a.cvLanguage, isNull);
    expect(a.hasCv, isTrue);
    expect(await b.downloadCvFile(employer, student), isNotNull);
    expect(
      await b.downloadCvFile(FakeSeed.unverifiedEmployer, student),
      isNull,
    );
    expect(await b.downloadCvFile(student, student), isNotNull);
  });

  test('removed, it is gone; kept on the phone between launches', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final b = testBackend()..remember(FakeStore(prefs, 'backend'));
    await b.uploadCvFile(student, 'cv.pdf', pdf());
    final again = testBackend()..remember(FakeStore(prefs, 'backend'));
    expect(await again.cvFileName(student), 'cv.pdf');
    await again.removeCvFile(student);
    expect(await again.cvFileName(student), isNull);
  });

  test('the server refusing the file becomes the app’s exception', () {
    expect(
      mapDbError(
        FirebaseFunctionsException(
          code: 'invalid-argument',
          message: 'cv_file_too_big',
        ),
      ),
      isA<CvFileTooBigException>(),
    );
    expect(
      mapDbError(
        FirebaseFunctionsException(
          code: 'invalid-argument',
          message: 'cv_file_not_pdf',
        ),
      ),
      isA<CvFileNotPdfException>(),
    );
  });
}

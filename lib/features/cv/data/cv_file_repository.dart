import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/firebase/api.dart';
import '../../../core/firebase/backend_config.dart';

/// « CV importé »: the PDF a student uploads as a second option next to the
/// CV drawn on the phone (CLAUDE.md §9). Stored in Cloud Storage at
/// `cvs/<student id>/cv.pdf`, through the server's functions only; its name
/// is kept in `student_profiles.cv_file_name`.
abstract interface class CvFileRepository {
  /// The uploaded file's name, or null when there is none.
  Future<String?> mine();

  /// Replaces the student's file. Throws [CvFileTooBigException] (over
  /// 5 MB) or [CvFileNotPdfException].
  Future<void> upload(String name, Uint8List bytes);

  Future<void> remove();

  /// [studentId]'s file: the caller's own, or an applicant's who joined it.
  /// Null when there is none or it may not be read.
  Future<Uint8List?> download(String studentId);
}

/// Checks done on the phone before sending anything.
void checkCvFile(Uint8List bytes) {
  if (bytes.length > CvFileTooBigException.maxBytes) {
    throw const CvFileTooBigException();
  }
  if (!FakeBackend.isPdf(bytes)) throw const CvFileNotPdfException();
}

class FirebaseCvFileRepository implements CvFileRepository {
  FirebaseCvFileRepository(this._api);

  final Api _api;

  @override
  Future<String?> mine() async => await _api.call('myCvFileName') as String?;

  @override
  Future<void> upload(String name, Uint8List bytes) async {
    checkCvFile(bytes);
    await _api.call('uploadCvFile', {
      'name': name.trim(),
      'bytes': base64Encode(bytes),
    });
  }

  @override
  Future<void> remove() => _api.call('removeCvFile');

  @override
  Future<Uint8List?> download(String studentId) async {
    try {
      final b64 = await _api.call('downloadCvFile', {'student_id': studentId});
      return b64 is String ? base64Decode(b64) : null;
    } on ServerException {
      return null; // not allowed
    }
  }
}

class FakeCvFileRepository implements CvFileRepository {
  FakeCvFileRepository(this._db, this._uid);

  final FakeBackend _db;
  final String Function() _uid;

  @override
  Future<String?> mine() => _db.cvFileName(_uid());

  @override
  Future<void> upload(String name, Uint8List bytes) {
    checkCvFile(bytes);
    return _db.uploadCvFile(_uid(), name, bytes);
  }

  @override
  Future<void> remove() => _db.removeCvFile(_uid());

  @override
  Future<Uint8List?> download(String studentId) =>
      _db.downloadCvFile(_uid(), studentId);
}

final cvFileRepositoryProvider = Provider<CvFileRepository>((ref) {
  ref.watch(sessionAccountProvider);
  return BackendConfig.isConfigured
      ? FirebaseCvFileRepository(Api.instance)
      : FakeCvFileRepository(
          ref.watch(fakeBackendProvider),
          currentUserId(ref),
        );
});

/// The name of the student's uploaded PDF (null = none).
final cvFileNameProvider = FutureProvider<String?>(
  (ref) => ref.watch(cvFileRepositoryProvider).mine(),
);

/// A file picked on the phone.
typedef PickedFile = ({String name, Uint8List bytes});

/// Opens the system picker on PDFs; null when cancelled. Tests override it.
abstract interface class PdfPicker {
  Future<PickedFile?> pick();
}

class SystemPdfPicker implements PdfPicker {
  const SystemPdfPicker();

  @override
  Future<PickedFile?> pick() async {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (f == null) return null;
    return (name: f.name, bytes: await f.readAsBytes());
  }
}

final pdfPickerProvider = Provider<PdfPicker>((ref) => const SystemPdfPicker());

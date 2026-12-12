import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/backend/errors.dart';
import '../../../core/backend/fake_backend.dart';
import '../../../core/backend/session.dart';
import '../../../core/supabase/supabase_config.dart';

/// « CV importé »: the PDF a student uploads as a second option next to the
/// CV drawn on the phone (CLAUDE.md §9). Stored in the private bucket `cvs`
/// at `<student id>/cv.pdf`; its name is kept in
/// `student_profiles.cv_file_name`.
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

class SupabaseCvFileRepository implements CvFileRepository {
  SupabaseCvFileRepository(this._db);

  final sb.SupabaseClient _db;

  static const _bucket = 'cvs';

  String get _uid => _db.auth.currentUser!.id;

  static String _path(String studentId) => '$studentId/cv.pdf';

  @override
  Future<String?> mine() => guardDb(() async {
    final row = await _db
        .from('student_profiles')
        .select('cv_file_name')
        .eq('id', _uid)
        .maybeSingle();
    return row?['cv_file_name'] as String?;
  });

  @override
  Future<void> upload(String name, Uint8List bytes) => guardDb(() async {
    checkCvFile(bytes);
    await _db.storage
        .from(_bucket)
        .uploadBinary(
          _path(_uid),
          bytes,
          fileOptions: const sb.FileOptions(
            contentType: 'application/pdf',
            upsert: true,
          ),
        );
    final n = name.trim();
    await _db
        .from('student_profiles')
        .update({
          'cv_file_name': n.isEmpty
              ? 'cv.pdf'
              : (n.length > 120 ? n.substring(0, 120) : n),
        })
        .eq('id', _uid);
  });

  @override
  Future<void> remove() => guardDb(() async {
    await _db
        .from('student_profiles')
        .update({'cv_file_name': null})
        .eq('id', _uid);
    await _db.storage.from(_bucket).remove([_path(_uid)]);
  });

  @override
  Future<Uint8List?> download(String studentId) async {
    try {
      return await guardDb(
        () => _db.storage.from(_bucket).download(_path(studentId)),
      );
    } on ServerException {
      return null; // not found or not allowed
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
  return SupabaseConfig.isConfigured
      ? SupabaseCvFileRepository(sb.Supabase.instance.client)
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

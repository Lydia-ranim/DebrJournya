import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/preferences.dart';
import 'data/student_repository.dart';
import 'domain/student_profile.dart';

/// The profile being filled in across B1–B3, for the first setup or for
/// « Modifier le profil ». Saved once, at the end of B3.
class StudentDraft extends Notifier<StudentProfile> {
  static const empty = StudentProfile(
    fullName: '',
    university: '',
    field: '',
    year: '',
    communeId: 0,
    phone: '',
  );

  @override
  StudentProfile build() => empty;

  /// Starts from [profile] (editing) or from a blank profile.
  void start(StudentProfile? profile) => state = profile ?? empty;

  void update(StudentProfile Function(StudentProfile p) change) =>
      state = change(state);

  /// Saves the draft as a finished profile and remembers on the device that
  /// setup is done.
  Future<void> save() async {
    final done = state.copyWith(onboarded: true);
    await ref.read(studentRepositoryProvider).save(done);
    state = done;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(PrefKeys.profileReady, true);
    await prefs.remove(PrefKeys.setupSkipped);
    ref.invalidate(myStudentProfileProvider);
  }
}

final studentDraftProvider = NotifierProvider<StudentDraft, StudentProfile>(
  StudentDraft.new,
);

/// The signed-in student's saved profile (null until set up).
final myStudentProfileProvider = FutureProvider<StudentProfile?>(
  (ref) => ref.watch(studentRepositoryProvider).mine(),
);

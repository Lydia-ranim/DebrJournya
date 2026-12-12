import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend/errors.dart';
import '../../core/storage/cache.dart';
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

  /// Starts from [profile] (editing) or from a blank profile. A setup that
  /// isn't finished picks up what was typed before the app closed.
  void start(StudentProfile? profile) {
    final unfinished = profile == null || !profile.onboarded;
    state = (unfinished ? _saved() : null) ?? profile ?? empty;
  }

  void update(StudentProfile Function(StudentProfile p) change) {
    state = change(state);
    // Kept on the phone while setting up (not while editing a finished one).
    if (!state.onboarded) {
      final row = {...state.toRow(), 'phone': state.phone};
      ref
          .read(sharedPreferencesProvider)
          .setString(PrefKeys.studentDraft, jsonEncode(row));
    }
  }

  StudentProfile? _saved() {
    final text = ref
        .read(sharedPreferencesProvider)
        .getString(PrefKeys.studentDraft);
    if (text == null) return null;
    try {
      return StudentProfile.fromRow(jsonDecode(text) as Map<String, dynamic>);
    } on Object {
      return null; // Unreadable (older app version): start again.
    }
  }

  /// Saves the draft as a finished profile and remembers on the device that
  /// setup is done.
  Future<void> save() async {
    final done = state.copyWith(onboarded: true);
    await ref.read(studentRepositoryProvider).save(done);
    state = done;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(PrefKeys.profileReady, true);
    await prefs.remove(PrefKeys.setupSkipped);
    await prefs.remove(PrefKeys.studentDraft);
    ref.invalidate(myStudentProfileProvider);
  }
}

final studentDraftProvider = NotifierProvider<StudentDraft, StudentProfile>(
  StudentDraft.new,
);

/// The signed-in student's saved profile (null until set up). The last one
/// loaded is kept on the phone, so the greeting, « Mon CV » and Réglages
/// still open offline (sign-out empties the cache).
final myStudentProfileProvider = FutureProvider<StudentProfile?>(
  (ref) async {
    final cache = ref.watch(listCacheProvider);
    const key = 'student_profile';
    try {
      final profile = await ref.watch(studentRepositoryProvider).mine();
      await cache.writeList(key, [
        if (profile != null) {...profile.toRow(), 'phone': profile.phone},
      ]);
      return profile;
    } on NoConnectionException {
      final rows = await cache.readList(key);
      if (rows == null) rethrow;
      return rows.isEmpty ? null : StudentProfile.fromRow(rows.single);
    }
  },
  // No automatic retry: while Riverpod retries (~40 s) everything awaiting
  // this profile (the router, « Mon CV ») just waits. Screens offer
  // « Réessayer » instead.
  retry: (_, _) => null,
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's [SharedPreferences], loaded once in `main()` and injected with
/// `sharedPreferencesProvider.overrideWithValue(prefs)` (tests do the same
/// with `SharedPreferences.setMockInitialValues`).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider'),
);

/// Keys of everything stored on the device, in one place.
abstract final class PrefKeys {
  static const languageCode = 'languageCode';
  static const onboardingSeen = 'onboardingSeen';

  /// Id of the account the keys below (and the saved lists) belong to.
  static const accountId = 'accountId';

  /// Role of the signed-in user, cached so the app opens offline.
  static const role = 'role';

  /// The signed-in user finished their profile (B1–B3 or C1).
  static const profileReady = 'profileReady';

  /// The student chose « Plus tard » on B1.
  static const setupSkipped = 'setupSkipped';

  /// The profile setup (B1–B3) as typed so far, so closing the app doesn't
  /// lose it (JSON, `student_profiles` columns + phone).
  static const studentDraft = 'studentDraft';

  /// The CV's own parts, kept on the phone only (F9): summary, experiences
  /// added by hand, certificates, CV language (JSON).
  static const cvExtras = 'cvExtras';

  /// E4 « CV par défaut »: attach the CV to applications (F6). Default on.
  static const cvAttach = 'cvAttach';

  /// F6: the latest decision (accepted / refused) the student has seen on
  /// B10; later ones put a count on the « Candidatures » tab (ISO date).
  static const decisionsSeen = 'decisionsSeen';

  /// Everything tied to the signed-in account (cleared on sign-out).
  static const account = [
    accountId,
    role,
    profileReady,
    setupSkipped,
    studentDraft,
    cvExtras,
    cvAttach,
    decisionsSeen,
  ];
}

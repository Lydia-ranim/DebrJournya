import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'api.dart';

/// Which backend the app talks to. Firebase (project `debrjournya-586af`)
/// when this build has its configuration (`android/app/google-services.json`
/// turned into `res/values/firebase.xml` by tool/firebase_android_values.py,
/// both kept out of Git); otherwise the fake repositories (tests, previews,
/// UI work without the project). `--dart-define=FAKE_BACKEND=true` forces the
/// fakes; `--dart-define=USE_EMULATORS=true` uses the local emulators
/// (`npm run serve` in functions/).
abstract final class BackendConfig {
  static const _forceFake = bool.fromEnvironment('FAKE_BACKEND');
  static const _useEmulators = bool.fromEnvironment('USE_EMULATORS');

  /// The emulators as seen from an Android emulator (the computer's
  /// localhost); override with `--dart-define=EMULATOR_HOST=…` on a phone.
  static const _emulatorHost = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );

  static bool _ready = false;

  /// True once Firebase started: the repositories use it.
  static bool get isConfigured => _ready;

  /// Starts Firebase before the first screen (restores the saved session).
  /// Without its configuration the app runs on the fakes.
  static Future<void> start() async {
    if (_forceFake || kIsWeb || !Platform.isAndroid) return;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    } on Object catch (e) {
      debugPrint('Firebase off, fake data: $e');
      return;
    }
    if (_useEmulators) {
      await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
      Api.instance.functions.useFunctionsEmulator(_emulatorHost, 5001);
    }
    _ready = true;
  }
}

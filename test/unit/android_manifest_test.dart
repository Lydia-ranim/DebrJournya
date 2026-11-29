import 'dart:io';

import 'package:debrjournya/features/auth/data/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// What only the release app on a phone needs, so no other test sees it.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('release builds may use the internet', () {
    // Flutter's template has it in the debug and profile manifests only.
    expect(
      manifest,
      contains('<uses-permission android:name="android.permission.INTERNET"/>'),
    );
  });

  test('sign-in links go to supabase_flutter, not to the router', () {
    expect(
      manifest,
      matches(
        RegExp(
          r'android:name="flutter_deeplinking_enabled"\s+'
          r'android:value="false"',
        ),
      ),
    );
  });

  test('the sign-in link opens the app', () {
    final url = Uri.parse(SupabaseAuthRepository.redirectUrl);
    expect(manifest, contains('android:scheme="${url.scheme}"'));
    expect(manifest, contains('android:host="${url.host}"'));
  });
}

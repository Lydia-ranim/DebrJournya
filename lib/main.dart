import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/geo/geo.dart';
import 'core/storage/preferences.dart';
import 'core/supabase/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android 15+ always does this; same layout on older phones.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  final geo = await loadGeo(rootBundle);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'AlgerianAdministrativeDivision (communes)',
    ], await rootBundle.loadString('assets/data/LICENSE-communes.txt'));
  });
  if (SupabaseConfig.isConfigured) {
    // Restores the saved session (if any) before the first screen.
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  }
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        geoProvider.overrideWithValue(geo),
      ],
      child: const DebrJournyaApp(),
    ),
  );
}

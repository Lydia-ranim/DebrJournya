import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/firebase/backend_config.dart';
import 'core/geo/geo.dart';
import 'core/push/push_service.dart';
import 'core/storage/cache.dart';
import 'core/storage/preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android 15+ always does this; same layout on older phones.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  final geo = await loadGeo(rootBundle);
  // Offline copies of the feed and « Mes candidatures » (local database).
  final cache = await SqliteListCache.open();
  await dropPreferencesCache(prefs);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'AlgerianAdministrativeDivision (communes)',
    ], await rootBundle.loadString('assets/data/LICENSE-communes.txt'));
  });
  // Firebase (restores the saved session before the first screen), when this
  // build has its configuration; otherwise the fake repositories.
  await BackendConfig.start();
  // Push notifications (FCM), with the same Firebase app.
  final push = await FirebasePushService.start();
  runApp(
    ProviderScope(
      overrides: [
        pushServiceProvider.overrideWithValue(push),
        sharedPreferencesProvider.overrideWithValue(prefs),
        geoProvider.overrideWithValue(geo),
        listCacheProvider.overrideWithValue(cache),
      ],
      child: const DebrJournyaApp(),
    ),
  );
}

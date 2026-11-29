import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preferences.dart';

/// The last lists loaded (feed, « Mes candidatures ») kept on the phone so
/// they open offline (CLAUDE.md §3). Rows are the server's JSON rows.
class JsonCache {
  JsonCache(this._prefs);

  final SharedPreferences _prefs;

  static const _prefix = 'cache.';

  /// The rows saved under [key], or null (none, or unreadable).
  List<Map<String, dynamic>>? readList(String key) {
    final raw = _prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      return [
        for (final row in jsonDecode(raw) as List)
          Map<String, dynamic>.from(row as Map),
      ];
    } on Object {
      return null;
    }
  }

  Future<void> writeList(String key, List<Map<String, dynamic>> rows) =>
      _prefs.setString('$_prefix$key', jsonEncode(rows));

  /// Forgets every cached list (sign-out: the next person on this phone
  /// must not see them). Other settings stay.
  Future<void> clear() async {
    final keys = [
      for (final k in _prefs.getKeys())
        if (k.startsWith(_prefix)) k,
    ];
    for (final k in keys) {
      await _prefs.remove(k);
    }
  }
}

final jsonCacheProvider = Provider<JsonCache>(
  (ref) => JsonCache(ref.watch(sharedPreferencesProvider)),
);

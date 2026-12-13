import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/preferences.dart';

/// Keeps a fake's state on the phone, so the app run without `env/dev.json`
/// remembers accounts, the session and profiles between launches, as
/// Firebase Auth does. Tests build their fakes without one: nothing is kept.
class FakeStore {
  FakeStore(this._prefs, String name) : _key = '$prefix$name';

  final SharedPreferences _prefs;
  final String _key;

  /// Prefix of every key the fakes keep (not cleared on sign-out: the
  /// accounts stay, as they would on the server).
  static const prefix = 'fake.';

  /// The state saved last, or null (none yet, or unreadable).
  Map<String, dynamic>? load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } on Object {
      return null;
    }
  }

  void save(Map<String, dynamic> state) =>
      unawaited(_prefs.setString(_key, jsonEncode(state)));
}

/// The store named [name] for the app's default fakes; null where the
/// device preferences aren't set up (some unit tests).
FakeStore? fakeStoreOf(Ref ref, String name) {
  final SharedPreferences prefs;
  try {
    prefs = ref.read(sharedPreferencesProvider);
  } on Object {
    return null;
  }
  return FakeStore(prefs, name);
}

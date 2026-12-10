import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../domain/cv.dart';

/// The CV's own parts ([CvExtras]), on the phone only (CLAUDE.md §3: no CV
/// data sent to a server to build it). Cleared with the account's other keys
/// at sign-out.
class CvExtrasStore extends Notifier<CvExtras> {
  @override
  CvExtras build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(PrefKeys.cvExtras);
    if (raw == null) return const CvExtras();
    try {
      return CvExtras.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } on Object {
      return const CvExtras();
    }
  }

  Future<void> save(CvExtras extras) async {
    state = extras;
    await ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.cvExtras, jsonEncode(extras.toJson()));
  }
}

final cvExtrasProvider = NotifierProvider<CvExtrasStore, CvExtras>(
  CvExtrasStore.new,
);

/// E4 « CV par défaut »: attach the CV to new applications (F6).
class CvAttachSetting extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).getBool(PrefKeys.cvAttach) ?? true;

  Future<void> set(bool on) async {
    state = on;
    await ref.read(sharedPreferencesProvider).setBool(PrefKeys.cvAttach, on);
  }
}

final cvAttachProvider = NotifierProvider<CvAttachSetting, bool>(
  CvAttachSetting.new,
);

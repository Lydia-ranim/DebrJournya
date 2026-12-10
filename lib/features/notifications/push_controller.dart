import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/locale_provider.dart';
import '../../core/push/push_service.dart';
import 'data/device_token_repository.dart';

/// Keeps the server's list of this phone's push tokens in step with who is
/// signed in: [activate] once a user with a role is home (asks permission,
/// saves the token, follows its renewals), [deactivate] before signing out
/// so the next account on the phone never gets the previous one's pushes.
class PushController {
  PushController(this._push, this._tokens, this._language);

  final PushService _push;
  final DeviceTokenRepository _tokens;

  /// The app's language now (`fr` / `ar`): the server writes pushes in it.
  final String Function() _language;

  String? _token;
  StreamSubscription<String>? _renewals;
  bool _active = false;

  /// The token saved on the server for the signed-in account (tests).
  @visibleForTesting
  String? get token => _token;

  Future<void> activate() async {
    if (!_push.available || _active) return;
    _active = true;
    try {
      // Refused: nothing to send to (asked again at the next launch, where
      // Android shows nothing once the user said no twice).
      if (!await _push.askPermission()) return;
      final token = await _push.token();
      if (token == null) return;
      await _save(token);
      _renewals ??= _push.tokenRefresh.listen(_save);
    } on Object catch (e) {
      debugPrint('push registration failed: $e');
      _active = false;
    }
  }

  Future<void> _save(String token) async {
    try {
      await _tokens.register(token, _push.platform, _language());
      _token = token;
    } on Object catch (e) {
      debugPrint('push token not saved: $e');
    }
  }

  /// The user picked another language: later pushes follow it.
  Future<void> languageChanged() async {
    final token = _token;
    if (token != null) await _save(token);
  }

  /// Offline, the token stays on the server until the next account on this
  /// phone takes it over (or FCM reports it gone).
  Future<void> deactivate() async {
    _active = false;
    // Stops at once; the returned future isn't needed (and under a test's
    // fake clock it never completes).
    unawaited(_renewals?.cancel());
    _renewals = null;
    final token = _token;
    _token = null;
    if (token == null) return;
    try {
      await _tokens.unregister(token);
    } on Object catch (e) {
      debugPrint('push token not removed: $e');
    }
  }
}

final pushControllerProvider = Provider<PushController>(
  (ref) => PushController(
    ref.watch(pushServiceProvider),
    ref.watch(deviceTokenRepositoryProvider),
    () =>
        (ref.read(localeProvider) ??
                resolveLocale(PlatformDispatcher.instance.locale, const []))
            .languageCode,
  ),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/session.dart';
import '../../../core/firebase/api.dart';
import '../../../core/firebase/backend_config.dart';

/// Where the server sends this phone's push notifications: its FCM token,
/// tied to the signed-in account (`device_tokens`, through functions only).
abstract interface class DeviceTokenRepository {
  /// Ties [token] to the signed-in account (taken over from an account that
  /// was signed in on this phone before). [language] (`fr` / `ar`) is the
  /// app's language on this phone: the pushes it gets are written in it.
  Future<void> register(String token, String platform, String language);

  /// Stops the pushes of the signed-in account to [token] (sign-out).
  Future<void> unregister(String token);
}

class FirebaseDeviceTokenRepository implements DeviceTokenRepository {
  FirebaseDeviceTokenRepository(this._api);

  final Api _api;

  @override
  Future<void> register(String token, String platform, String language) =>
      _api.call('registerDeviceToken', {
        'p_token': token,
        'p_platform': platform,
        'p_locale': language,
      });

  @override
  Future<void> unregister(String token) =>
      _api.call('unregisterDeviceToken', {'p_token': token});
}

/// Same rules in memory: one account per token.
class FakeDeviceTokenRepository implements DeviceTokenRepository {
  FakeDeviceTokenRepository(this._uid);

  final String Function() _uid;

  /// token → account id.
  final tokens = <String, String>{};

  /// token → language of the pushes.
  final languages = <String, String>{};

  @override
  Future<void> register(String token, String platform, String language) async {
    tokens[token] = _uid();
    languages[token] = language;
  }

  @override
  Future<void> unregister(String token) async {
    if (tokens[token] != _uid()) return;
    tokens.remove(token);
    languages.remove(token);
  }
}

final deviceTokenRepositoryProvider = Provider<DeviceTokenRepository>(
  (ref) => BackendConfig.isConfigured
      ? FirebaseDeviceTokenRepository(Api.instance)
      : FakeDeviceTokenRepository(currentUserId(ref)),
);

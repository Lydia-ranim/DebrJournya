import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Why a push was sent (the server's `notifications.kind`).
enum PushKind { applicationReceived, applicationAccepted, applicationDeclined }

/// What a notification is about: where tapping it leads.
@immutable
class PushTarget {
  const PushTarget(this.kind, {this.applicationId, this.postId});

  final PushKind kind;
  final String? applicationId;
  final String? postId;

  /// Reads the `data` of an FCM message (null: not one of ours).
  static PushTarget? fromData(Map<String, dynamic> data) {
    final kind = switch (data['kind']) {
      'application_received' => PushKind.applicationReceived,
      'application_accepted' => PushKind.applicationAccepted,
      'application_declined' => PushKind.applicationDeclined,
      _ => null,
    };
    if (kind == null) return null;
    return PushTarget(
      kind,
      applicationId: data['application_id'] as String?,
      postId: data['post_id'] as String?,
    );
  }
}

/// A notification that arrived while the app was open (the phone shows
/// nothing then: the app does).
@immutable
class PushMessage {
  const PushMessage({required this.title, required this.body, this.target});

  final String title;
  final String body;
  final PushTarget? target;
}

/// The phone's side of push notifications (FCM).
abstract interface class PushService {
  /// False when this build has no push (no Firebase configuration).
  bool get available;

  /// `android` or `ios`, as the server stores it.
  String get platform;

  /// Asks to show notifications (Android 13+, iOS). True if allowed.
  Future<bool> askPermission();

  /// This phone's address for pushes (null: none yet).
  Future<String?> token();

  Stream<String> get tokenRefresh;

  /// Notifications received while the app is open.
  Stream<PushMessage> get foreground;

  /// Notifications tapped while the app was in the background.
  Stream<PushTarget> get opened;

  /// The notification that opened the app from closed, if any.
  Future<PushTarget?> launchTarget();
}

/// No push: builds without Firebase, iOS for now, and tests.
class NoPushService implements PushService {
  const NoPushService();

  @override
  bool get available => false;
  @override
  String get platform => 'android';
  @override
  Future<bool> askPermission() async => false;
  @override
  Future<String?> token() async => null;
  @override
  Stream<String> get tokenRefresh => const Stream.empty();
  @override
  Stream<PushMessage> get foreground => const Stream.empty();
  @override
  Stream<PushTarget> get opened => const Stream.empty();
  @override
  Future<PushTarget?> launchTarget() async => null;
}

/// FCM through Firebase. Built by [start] once Firebase is up.
class FirebasePushService implements PushService {
  FirebasePushService._(this._messaging);

  final FirebaseMessaging _messaging;

  /// Starts Firebase from the app's native configuration
  /// (`android/app/google-services.json`, kept out of Git). Without it, or
  /// on a platform not set up, returns [NoPushService].
  static Future<PushService> start() async {
    if (kIsWeb || !Platform.isAndroid) return const NoPushService();
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      return FirebasePushService._(FirebaseMessaging.instance);
    } on Object catch (e) {
      debugPrint('push off: $e');
      return const NoPushService();
    }
  }

  @override
  bool get available => true;

  @override
  String get platform => Platform.isIOS ? 'ios' : 'android';

  @override
  Future<bool> askPermission() async {
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  // The server sends with FCM HTTP v1 `message.token`, so the app keeps the
  // registration token. firebase_messaging 17 deprecates it for installation
  // ids (FID, « direct send »), too new to be documented server-side yet:
  // revisit when it is.
  @override
  // ignore: deprecated_member_use
  Future<String?> token() => _messaging.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get foreground => FirebaseMessaging.onMessage.map(
    (m) => PushMessage(
      title: m.notification?.title ?? '',
      body: m.notification?.body ?? '',
      target: PushTarget.fromData(m.data),
    ),
  );

  @override
  Stream<PushTarget> get opened => FirebaseMessaging.onMessageOpenedApp
      .map((m) => PushTarget.fromData(m.data))
      .where((t) => t != null)
      .cast<PushTarget>();

  @override
  Future<PushTarget?> launchTarget() async {
    final m = await _messaging.getInitialMessage();
    return m == null ? null : PushTarget.fromData(m.data);
  }
}

/// Set in `main()` once Firebase is started; no push otherwise.
final pushServiceProvider = Provider<PushService>(
  (ref) => const NoPushService(),
);

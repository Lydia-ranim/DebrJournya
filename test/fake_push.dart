import 'dart:async';

import 'package:debrjournya/core/push/push_service.dart';

/// A phone with push: the test decides the permission answer and plays the
/// token renewals, messages that arrive and notifications tapped.
class FakePushService implements PushService {
  FakePushService({
    this.allowed = true,
    this.currentToken = 'token-1',
    this.launch,
  });

  bool allowed;
  String? currentToken;
  PushTarget? launch;
  int asked = 0;

  final renewals = StreamController<String>.broadcast();
  final arrivals = StreamController<PushMessage>.broadcast();
  final taps = StreamController<PushTarget>.broadcast();

  @override
  bool get available => true;

  @override
  String get platform => 'android';

  @override
  Future<bool> askPermission() async {
    asked++;
    return allowed;
  }

  @override
  Future<String?> token() async => currentToken;

  @override
  Stream<String> get tokenRefresh => renewals.stream;

  @override
  Stream<PushMessage> get foreground => arrivals.stream;

  @override
  Stream<PushTarget> get opened => taps.stream;

  @override
  Future<PushTarget?> launchTarget() async {
    final target = launch;
    launch = null;
    return target;
  }
}

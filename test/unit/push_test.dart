import 'package:debrjournya/core/push/push_service.dart';
import 'package:debrjournya/core/router/app_router.dart';
import 'package:debrjournya/features/notifications/data/device_token_repository.dart';
import 'package:debrjournya/features/notifications/push_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_push.dart';

void main() {
  group('PushTarget.fromData (the data the Edge Function sends)', () {
    test('the three kinds', () {
      final received = PushTarget.fromData({
        'kind': 'application_received',
        'application_id': 'a1',
        'post_id': 'p1',
      })!;
      expect(received.kind, PushKind.applicationReceived);
      expect(received.applicationId, 'a1');
      expect(received.postId, 'p1');
      expect(
        PushTarget.fromData({'kind': 'application_accepted'})!.kind,
        PushKind.applicationAccepted,
      );
      expect(
        PushTarget.fromData({'kind': 'application_declined'})!.kind,
        PushKind.applicationDeclined,
      );
    });

    test('not ours: null', () {
      expect(PushTarget.fromData({}), isNull);
      expect(PushTarget.fromData({'kind': 'promo'}), isNull);
    });
  });

  group('pushDestination', () {
    test('employer: the post\'s applicants, or all of them', () {
      expect(
        pushDestination(
          const PushTarget(PushKind.applicationReceived, postId: 'p1'),
        ),
        Routes.postCandidates('p1'),
      );
      expect(
        pushDestination(const PushTarget(PushKind.applicationReceived)),
        Routes.employerCandidates,
      );
    });

    test('student: « Mes candidatures »', () {
      for (final kind in [
        PushKind.applicationAccepted,
        PushKind.applicationDeclined,
      ]) {
        expect(
          pushDestination(PushTarget(kind, postId: 'p1')),
          Routes.studentApplications,
        );
      }
    });
  });

  group('PushController', () {
    late String uid;
    late String language;
    late FakePushService push;
    late FakeDeviceTokenRepository tokens;
    late PushController controller;

    setUp(() {
      uid = 'student-1';
      language = 'fr';
      push = FakePushService();
      tokens = FakeDeviceTokenRepository(() => uid);
      controller = PushController(push, tokens, () => language);
    });

    test(
      'activate: asks, saves the token for the account, in its language',
      () async {
        await controller.activate();
        expect(push.asked, 1);
        expect(tokens.tokens, {'token-1': 'student-1'});
        expect(tokens.languages, {'token-1': 'fr'});
        expect(controller.token, 'token-1');
      },
    );

    test('activating again does nothing more', () async {
      await controller.activate();
      await controller.activate();
      expect(push.asked, 1);
    });

    test('a renewed token is saved', () async {
      await controller.activate();
      push.renewals.add('token-2');
      await pumpEventQueue();
      expect(tokens.tokens['token-2'], 'student-1');
      expect(controller.token, 'token-2');
    });

    test('permission refused: nothing saved', () async {
      push.allowed = false;
      await controller.activate();
      expect(tokens.tokens, isEmpty);
      expect(controller.token, isNull);
    });

    test('no token yet: nothing saved', () async {
      push.currentToken = null;
      await controller.activate();
      expect(tokens.tokens, isEmpty);
    });

    test('no push on this build: never asks', () async {
      final none = PushController(const NoPushService(), tokens, () => 'fr');
      await none.activate();
      expect(tokens.tokens, isEmpty);
    });

    test('another language: the token is saved again with it', () async {
      await controller.activate();
      language = 'ar';
      await controller.languageChanged();
      expect(tokens.languages['token-1'], 'ar');
    });

    test('language changed before any token: nothing to do', () async {
      await controller.languageChanged();
      expect(tokens.tokens, isEmpty);
    });

    test('deactivate (sign-out): the token leaves the account, renewals '
        'are no longer followed, the next account takes the phone', () async {
      await controller.activate();
      await controller.deactivate();
      expect(tokens.tokens, isEmpty);
      expect(controller.token, isNull);
      push.renewals.add('token-2');
      await pumpEventQueue();
      expect(tokens.tokens, isEmpty);

      uid = 'employer-1';
      await controller.activate();
      expect(tokens.tokens, {'token-1': 'employer-1'});
    });

    test('a server error never reaches the screens', () async {
      final failing = PushController(push, _FailingTokens(), () => 'fr');
      await failing.activate();
      expect(failing.token, isNull);
      await failing.deactivate();
    });
  });
}

class _FailingTokens implements DeviceTokenRepository {
  @override
  Future<void> register(String token, String platform, String language) =>
      Future.error(Exception('offline'));

  @override
  Future<void> unregister(String token) => Future.error(Exception('offline'));
}

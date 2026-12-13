import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:debrjournya/core/backend/errors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a function answers when a rule refuses the call
/// (functions/src/lib/db.ts `rule` / `invalid`).
FirebaseFunctionsException fn(
  String message, {
  String code = 'failed-precondition',
}) => FirebaseFunctionsException(message: message, code: code);

void main() {
  test('network failures become NoConnectionException', () {
    expect(
      mapDbError(const SocketException('down')),
      isA<NoConnectionException>(),
    );
    expect(
      mapDbError(fn('', code: 'unavailable')),
      isA<NoConnectionException>(),
    );
    expect(
      mapDbError(fn('', code: 'deadline-exceeded')),
      isA<NoConnectionException>(),
    );
    expect(
      mapDbError(FirebaseAuthException(code: 'network-request-failed')),
      isA<NoConnectionException>(),
    );
  });

  test('a server failure is a ServerException, not offline', () {
    expect(
      mapDbError(fn('server_error', code: 'internal')),
      isA<ServerException>(),
    );
  });

  test('server rules become their own exception', () {
    expect(
      mapDbError(fn('safe_text_no_contact', code: 'invalid-argument')),
      isA<ContactInfoException>(),
    );
    expect(mapDbError(fn('post_limit_reached')), isA<PostLimitException>());
    expect(
      mapDbError(fn('unpaid_needs_verification')),
      isA<UnpaidNeedsVerificationException>(),
    );
    expect(mapDbError(fn('post_not_open')), isA<PostNotOpenException>());
    expect(mapDbError(fn('post_full')), isA<PostFullException>());
    expect(mapDbError(fn('applications_once')), isA<AlreadyAppliedException>());
    expect(
      mapDbError(fn('profile_incomplete')),
      isA<ProfileIncompleteException>(),
    );
    expect(mapDbError(fn('post_in_past')), isA<PostInPastException>());
    expect(
      mapDbError(fn('post_has_accepted')),
      isA<PostHasAcceptedException>(),
    );
    expect(
      mapDbError(fn('places_below_accepted')),
      isA<PlacesBelowAcceptedException>(),
    );
    expect(
      mapDbError(fn('too_many_messages')),
      isA<TooManyMessagesException>(),
    );
    expect(
      mapDbError(fn('cv_file_too_big', code: 'invalid-argument')),
      isA<CvFileTooBigException>(),
    );
    expect(
      mapDbError(fn('cv_file_not_pdf', code: 'invalid-argument')),
      isA<CvFileNotPdfException>(),
    );
  });

  test('anything else is a ServerException; app exceptions pass through', () {
    expect(
      mapDbError(fn('posts_pay', code: 'invalid-argument')),
      isA<ServerException>(),
    );
    expect(mapDbError(const PostFullException()), isA<PostFullException>());
    expect(mapDbError(StateError('x')), isA<ServerException>());
  });
}

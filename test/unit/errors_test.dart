import 'dart:io';

import 'package:debrjournya/core/backend/errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

sb.PostgrestException pg(String message, {String code = 'P0001'}) =>
    sb.PostgrestException(message: message, code: code);

void main() {
  test('network failures become NoConnectionException', () {
    expect(
      mapDbError(const SocketException('down')),
      isA<NoConnectionException>(),
    );
    expect(
      mapDbError(http.ClientException('Failed host lookup')),
      isA<NoConnectionException>(),
    );
  });

  test('an auth call that never reached the server is offline', () {
    expect(
      mapDbError(sb.AuthRetryableFetchException(message: 'Failed host lookup')),
      isA<NoConnectionException>(),
    );
  });

  test('a server error (5xx) is a ServerException, not offline', () {
    expect(
      mapDbError(
        sb.AuthRetryableFetchException(message: 'boom', statusCode: '500'),
      ),
      isA<ServerException>(),
    );
  });

  test('database rules become their own exception', () {
    expect(
      mapDbError(
        pg(
          'value for domain safe_text violates check constraint '
          '"safe_text_no_contact"',
          code: '23514',
        ),
      ),
      isA<ContactInfoException>(),
    );
    expect(mapDbError(pg('post_limit_reached')), isA<PostLimitException>());
    expect(
      mapDbError(pg('unpaid_needs_verification')),
      isA<UnpaidNeedsVerificationException>(),
    );
    expect(mapDbError(pg('post_not_open')), isA<PostNotOpenException>());
    expect(mapDbError(pg('post_full')), isA<PostFullException>());
    expect(
      mapDbError(
        pg(
          'duplicate key value violates unique constraint '
          '"applications_once"',
          code: '23505',
        ),
      ),
      isA<AlreadyAppliedException>(),
    );
    expect(
      mapDbError(pg('profile_incomplete')),
      isA<ProfileIncompleteException>(),
    );
    expect(mapDbError(pg('post_in_past')), isA<PostInPastException>());
  });

  test('anything else is a ServerException; app exceptions pass through', () {
    expect(mapDbError(pg('boom', code: 'XX000')), isA<ServerException>());
    expect(mapDbError(const PostFullException()), isA<PostFullException>());
    expect(mapDbError(StateError('x')), isA<ServerException>());
  });
}

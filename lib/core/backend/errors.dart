import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// The network is unreachable (offline, DNS failure, timeout).
class NoConnectionException implements Exception {
  const NoConnectionException();
}

/// A phone number, e-mail, link or @handle was typed in free text (spec F7).
class ContactInfoException implements Exception {
  const ContactInfoException();
}

/// A free employer already has 3 open posts.
class PostLimitException implements Exception {
  const PostLimitException();
}

/// Unpaid (volunteering) posts need a verified employer.
class UnpaidNeedsVerificationException implements Exception {
  const UnpaidNeedsVerificationException();
}

/// The post was closed, filled or is over.
class PostNotOpenException implements Exception {
  const PostNotOpenException();
}

/// Every place of the post is taken.
class PostFullException implements Exception {
  const PostFullException();
}

/// The student already applied to this post.
class AlreadyAppliedException implements Exception {
  const AlreadyAppliedException();
}

/// The profile (or the phone number) has to be completed first.
class ProfileIncompleteException implements Exception {
  const ProfileIncompleteException();
}

/// A single-date post whose date is over.
class PostInPastException implements Exception {
  const PostInPastException();
}

/// Anything else the server refused or failed with.
/// F4: someone is accepted, the dates, hours and pay can't change.
class PostHasAcceptedException implements Exception {
  const PostHasAcceptedException();
}

/// F4: fewer places than people already accepted.
class PlacesBelowAcceptedException implements Exception {
  const PlacesBelowAcceptedException();
}

/// More than 5 messages to the team in a day (D5).
class TooManyMessagesException implements Exception {
  const TooManyMessagesException();
}

/// « CV importé »: the file is over [maxBytes] (5 MB, the bucket's limit).
class CvFileTooBigException implements Exception {
  const CvFileTooBigException();

  static const maxBytes = 5 * 1024 * 1024;
}

/// « CV importé »: the file picked is not a PDF.
class CvFileNotPdfException implements Exception {
  const CvFileNotPdfException();
}

class ServerException implements Exception {
  const ServerException([this.detail]);

  final String? detail;

  @override
  String toString() => 'ServerException($detail)';
}

/// Turns a Supabase / network error into one of the exceptions above, so
/// screens only deal with the app's own error types. The rule names come
/// from the database (`raise exception '<name>'` and constraint names in
/// `supabase/migrations`).
Exception mapDbError(Object error) {
  if (error is Exception && _isAppException(error)) return error;
  if (error is sb.AuthRetryableFetchException && error.statusCode != null) {
    // Supabase uses the same type for a 5xx answer: the server was reached.
    return ServerException('${error.statusCode} ${error.message}');
  }
  if (error is SocketException ||
      error is TimeoutException ||
      error is http.ClientException ||
      error is sb.AuthRetryableFetchException) {
    return const NoConnectionException();
  }
  if (error is sb.StorageException) {
    final text = '${error.statusCode} ${error.message}';
    if (text.contains('413') || text.toLowerCase().contains('too large')) {
      return const CvFileTooBigException();
    }
    if (text.toLowerCase().contains('mime')) {
      return const CvFileNotPdfException();
    }
    return ServerException(error.message);
  }
  if (error is sb.PostgrestException) {
    final text = '${error.message} ${error.details ?? ''}';
    if (text.contains('safe_text_no_contact') ||
        text.contains('has_contact_info')) {
      return const ContactInfoException();
    }
    const rules = <String, Exception>{
      'post_limit_reached': PostLimitException(),
      'unpaid_needs_verification': UnpaidNeedsVerificationException(),
      'post_not_open': PostNotOpenException(),
      'post_full': PostFullException(),
      'applications_once': AlreadyAppliedException(),
      'profile_incomplete': ProfileIncompleteException(),
      'employer_profile_missing': ProfileIncompleteException(),
      'post_in_past': PostInPastException(),
      'too_many_messages': TooManyMessagesException(),
      'post_has_accepted': PostHasAcceptedException(),
      'places_below_accepted': PlacesBelowAcceptedException(),
    };
    for (final rule in rules.entries) {
      if (text.contains(rule.key)) return rule.value;
    }
    return ServerException(error.message);
  }
  return ServerException(error.toString());
}

bool _isAppException(Exception e) =>
    e is NoConnectionException ||
    e is ContactInfoException ||
    e is PostLimitException ||
    e is UnpaidNeedsVerificationException ||
    e is PostNotOpenException ||
    e is PostFullException ||
    e is AlreadyAppliedException ||
    e is ProfileIncompleteException ||
    e is PostInPastException ||
    e is TooManyMessagesException ||
    e is PostHasAcceptedException ||
    e is PlacesBelowAcceptedException ||
    e is CvFileTooBigException ||
    e is CvFileNotPdfException ||
    e is ServerException;

/// Runs a database call and rethrows its failure as an app exception.
Future<T> guardDb<T>(Future<T> Function() run) async {
  try {
    return await run();
  } catch (e) {
    throw mapDbError(e);
  }
}

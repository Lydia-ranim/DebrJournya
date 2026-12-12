import 'package:flutter/foundation.dart';

import 'post.dart';

/// C8 « Candidats suggérés »: a student near one of the employer's posts who
/// is free on its slots and hasn't applied. Only what the list shows leaves
/// the server: first name + initial, studies, commune, match.
@immutable
class SuggestedStudent {
  const SuggestedStudent({
    required this.studentId,
    required this.shortName,
    required this.field,
    required this.year,
    required this.communeId,
    required this.match,
    this.matchingCells = 0,
    this.invited = false,
  });

  final String studentId;

  /// « Lina B. »
  final String shortName;

  /// `Catalog` keys (or `~typed text`).
  final String field;
  final String year;
  final int communeId;
  final int match;

  /// Grid cells of the student that the post's hours fall in.
  final int matchingCells;
  final bool invited;

  SuggestedStudent copyWith({bool? invited}) => SuggestedStudent(
    studentId: studentId,
    shortName: shortName,
    field: field,
    year: year,
    communeId: communeId,
    match: match,
    matchingCells: matchingCells,
    invited: invited ?? this.invited,
  );

  /// « Lina Bensalem » → « Lina B. »: first name and the last word's
  /// initial, as C6 shows applicants (same as `post_suggestions` in SQL).
  static String shorten(String fullName) {
    final words = fullName.trim().split(RegExp(r'\s+'));
    if (words.length < 2 || words.last.isEmpty) return fullName.trim();
    final initial = String.fromCharCode(words.last.runes.first).toUpperCase();
    return '${words.first} $initial.';
  }

  factory SuggestedStudent.fromRow(Map<String, dynamic> r) => SuggestedStudent(
    studentId: r['student_id'] as String,
    shortName: r['short_name'] as String,
    field: r['field_of_study'] as String,
    year: r['study_year'] as String,
    communeId: r['commune_id'] as int,
    match: r['match'] as int? ?? 0,
    matchingCells: r['matching_cells'] as int? ?? 0,
    invited: r['invited'] as bool? ?? false,
  );
}

/// B10 « Invitations »: an employer invited the student to apply to a post.
@immutable
class Invitation {
  const Invitation({
    required this.postId,
    required this.title,
    required this.kind,
    required this.employerName,
    this.employerVerified = false,
    required this.communeId,
    required this.createdAt,
  });

  final String postId;
  final String title;
  final PostKind kind;
  final String employerName;
  final bool employerVerified;
  final int communeId;
  final DateTime createdAt;

  factory Invitation.fromRow(Map<String, dynamic> r) => Invitation(
    postId: r['post_id'] as String,
    title: r['title'] as String,
    kind: PostKind.values.byName(r['kind'] as String),
    employerName: r['employer_name'] as String,
    employerVerified: r['employer_verified'] as bool? ?? false,
    communeId: r['commune_id'] as int,
    createdAt: DateTime.parse(r['created_at'] as String),
  );
}

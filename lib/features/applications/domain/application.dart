import 'package:flutter/foundation.dart';

import '../../../core/backend/rows.dart';
import '../../../core/matching/schedule.dart';
import '../../posts/domain/post.dart';

/// Envoyée → Vue → Acceptée / Refusée.
enum ApplicationStatus { sent, viewed, accepted, declined }

/// One of the student's applications (B10), with the post summary.
@immutable
class MyApplication {
  const MyApplication({
    required this.id,
    required this.postId,
    required this.status,
    this.message = '',
    this.match = 0,
    required this.createdAt,
    this.decidedAt,
    required this.title,
    required this.kind,
    required this.employerId,
    required this.employerName,
    this.employerVerified = false,
    required this.paid,
    this.payAmount,
    this.payUnit,
    required this.schedule,
    required this.communeId,
    required this.address,
    this.postStatus = PostStatus.open,
    this.isPast = false,
  });

  final String id;
  final String postId;
  final ApplicationStatus status;
  final String message;
  final int match;
  final DateTime createdAt;
  final DateTime? decidedAt;
  final String title;
  final PostKind kind;
  final String employerId;
  final String employerName;
  final bool employerVerified;
  final bool paid;
  final int? payAmount;
  final PayUnit? payUnit;
  final Schedule schedule;
  final int communeId;
  final String address;
  final PostStatus postStatus;
  final bool isPast;

  /// B10 « Actives »: the post's date isn't over yet. An answer (accepted
  /// or declined) stays there until then, as in the mockup; a pending one
  /// leaves once the post closes or fills. Everything else is « Passées ».
  bool get isActive => switch (status) {
    ApplicationStatus.accepted || ApplicationStatus.declined => !isPast,
    _ => postStatus == PostStatus.open && !isPast,
  };

  factory MyApplication.fromRow(Map<String, dynamic> r) => MyApplication(
    id: r['id'] as String,
    postId: r['post_id'] as String,
    status: ApplicationStatus.values.byName(r['status'] as String),
    message: r['message'] as String? ?? '',
    match: r['match'] as int? ?? 0,
    createdAt: DateTime.parse(r['created_at'] as String),
    decidedAt: r['decided_at'] == null
        ? null
        : DateTime.parse(r['decided_at'] as String),
    title: r['title'] as String,
    kind: PostKind.values.byName(r['kind'] as String),
    employerId: r['employer_id'] as String,
    employerName: r['employer_name'] as String,
    employerVerified: r['employer_verified'] as bool? ?? false,
    paid: r['paid'] as bool,
    payAmount: r['pay_amount'] as int?,
    payUnit: r['pay_unit'] == null
        ? null
        : PayUnit.values.byName(r['pay_unit'] as String),
    schedule: Rows.schedule(r),
    communeId: r['commune_id'] as int,
    address: r['address'] as String,
    postStatus: PostStatus.values.byName(r['post_status'] as String),
    isPast: r['is_past'] as bool? ?? false,
  );

  Map<String, dynamic> toRow() => {
    'id': id,
    'post_id': postId,
    'status': status.name,
    'message': message,
    'match': match,
    'created_at': createdAt.toIso8601String(),
    'decided_at': decidedAt?.toIso8601String(),
    'title': title,
    'kind': kind.name,
    'employer_id': employerId,
    'employer_name': employerName,
    'employer_verified': employerVerified,
    'paid': paid,
    'pay_amount': payAmount,
    'pay_unit': payUnit?.name,
    ...Rows.scheduleRow(schedule),
    'commune_id': communeId,
    'address': address,
    'post_status': postStatus.name,
    'is_past': isPast,
  };
}

/// A student who applied to one of the employer's posts (C6, C7).
@immutable
class Applicant {
  const Applicant({
    required this.id,
    required this.postId,
    required this.postTitle,
    required this.studentId,
    required this.fullName,
    required this.university,
    required this.field,
    required this.year,
    required this.communeId,
    this.languages = const [],
    this.skills = const [],
    this.bio = '',
    this.message = '',
    required this.status,
    this.match = 0,
    required this.createdAt,
    this.matchingCells = 0,
    this.postSkills = const [],
    this.cvLanguage,
    this.cvFile = false,
  });

  final String id;
  final String postId;
  final String postTitle;
  final String studentId;
  final String fullName;
  final String university;
  final String field;
  final String year;
  final int communeId;
  final List<String> languages;
  final List<String> skills;
  final String bio;
  final String message;
  final ApplicationStatus status;
  final int match;
  final DateTime createdAt;

  /// Grid cells of the student that the post's hours fall in.
  final int matchingCells;
  final List<String> postSkills;

  /// F6: the language of the CV the student joined (`fr` / `ar`); null when
  /// none was joined.
  final String? cvLanguage;

  /// « CV importé »: the student joined the PDF they uploaded instead.
  final bool cvFile;

  /// Some CV was joined (drawn or uploaded).
  bool get hasCv => cvFile || cvLanguage != null;

  factory Applicant.fromRow(Map<String, dynamic> r) => Applicant(
    id: r['id'] as String,
    postId: r['post_id'] as String,
    postTitle: r['post_title'] as String,
    studentId: r['student_id'] as String,
    fullName: r['full_name'] as String,
    university: r['university'] as String,
    field: r['field_of_study'] as String,
    year: r['study_year'] as String,
    communeId: r['commune_id'] as int,
    languages: Rows.strings(r['languages']),
    skills: Rows.strings(r['skills']),
    bio: r['bio'] as String? ?? '',
    message: r['message'] as String? ?? '',
    status: ApplicationStatus.values.byName(r['status'] as String),
    match: r['match'] as int? ?? 0,
    createdAt: DateTime.parse(r['created_at'] as String),
    matchingCells: r['matching_cells'] as int? ?? 0,
    postSkills: Rows.strings(r['post_skills']),
    cvLanguage: r['cv_language'] as String?,
    cvFile: r['cv_file'] as bool? ?? false,
  );
}

/// The other side of an accepted application (D3).
@immutable
class Contact {
  const Contact({required this.name, required this.phone});

  final String name;

  /// +213XXXXXXXXX
  final String phone;
}

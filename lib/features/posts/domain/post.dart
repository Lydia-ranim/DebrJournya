import 'package:flutter/foundation.dart';

import '../../../core/backend/rows.dart';
import '../../../core/matching/schedule.dart';

enum PostKind { job, mission, event }

enum PostCategory { service, events, tutoring, sales, other }

enum PayUnit { hour, day, service, month }

/// Ouverte / Pourvue / Fermée.
enum PostStatus { open, filled, closed }

/// What an employer fills in C3 (everything but the server's columns).
@immutable
class PostDraft {
  const PostDraft({
    required this.kind,
    required this.title,
    required this.category,
    required this.paid,
    this.payAmount,
    this.payUnit,
    required this.schedule,
    required this.communeId,
    required this.address,
    required this.places,
    this.skills = const [],
    this.languages = const [],
    required this.description,
  });

  final PostKind kind;
  final String title;
  final PostCategory category;
  final bool paid;
  final int? payAmount;
  final PayUnit? payUnit;
  final Schedule schedule;
  final int communeId;
  final String address;
  final int places;
  final List<String> skills;
  final List<String> languages;
  final String description;

  Map<String, dynamic> toRow(String employerId) => {
    'employer_id': employerId,
    'kind': kind.name,
    'title': title.trim(),
    'category': category.name,
    'paid': paid,
    'pay_amount': paid ? payAmount : null,
    'pay_unit': paid ? payUnit?.name : null,
    ...Rows.scheduleRow(schedule),
    'commune_id': communeId,
    'address': address.trim(),
    'places': places,
    'skills': skills,
    'languages': languages,
    'description': description.trim(),
  };
}

/// A post as the feed, the details screen and the employer's list show it.
/// [match], [distanceKm] and [matchingCells] are for the signed-in student;
/// [applicants] / [newApplicants] for the post's employer.
@immutable
class Post {
  const Post({
    required this.id,
    required this.employerId,
    required this.employerName,
    this.employerVerified = false,
    required this.kind,
    required this.title,
    required this.category,
    required this.paid,
    this.payAmount,
    this.payUnit,
    required this.schedule,
    required this.communeId,
    required this.address,
    required this.places,
    this.acceptedCount = 0,
    this.skills = const [],
    this.languages = const [],
    required this.description,
    this.status = PostStatus.open,
    required this.createdAt,
    this.isPast = false,
    this.distanceKm,
    this.match,
    this.matchingCells = 0,
    this.applied = false,
    this.applicants = 0,
    this.newApplicants = 0,
  });

  final String id;
  final String employerId;
  final String employerName;
  final bool employerVerified;
  final PostKind kind;
  final String title;
  final PostCategory category;
  final bool paid;
  final int? payAmount;
  final PayUnit? payUnit;
  final Schedule schedule;
  final int communeId;
  final String address;
  final int places;
  final int acceptedCount;
  final List<String> skills;
  final List<String> languages;
  final String description;
  final PostStatus status;
  final DateTime createdAt;
  final bool isPast;
  final double? distanceKm;
  final int? match;
  final int matchingCells;
  final bool applied;
  final int applicants;
  final int newApplicants;

  /// What the C3 form edits (F4 « Modifier »).
  PostDraft toDraft() => PostDraft(
    kind: kind,
    title: title,
    category: category,
    paid: paid,
    payAmount: payAmount,
    payUnit: payUnit,
    schedule: schedule,
    communeId: communeId,
    address: address,
    places: places,
    skills: skills,
    languages: languages,
    description: description,
  );

  /// Open, not over and with a place left: a student can apply.
  bool get acceptsApplications =>
      status == PostStatus.open && !isPast && acceptedCount < places;

  Post copyWith({
    PostStatus? status,
    int? acceptedCount,
    bool? applied,
    int? applicants,
    int? newApplicants,
    bool? isPast,
  }) => Post(
    id: id,
    employerId: employerId,
    employerName: employerName,
    employerVerified: employerVerified,
    kind: kind,
    title: title,
    category: category,
    paid: paid,
    payAmount: payAmount,
    payUnit: payUnit,
    schedule: schedule,
    communeId: communeId,
    address: address,
    places: places,
    acceptedCount: acceptedCount ?? this.acceptedCount,
    skills: skills,
    languages: languages,
    description: description,
    status: status ?? this.status,
    createdAt: createdAt,
    isPast: isPast ?? this.isPast,
    distanceKm: distanceKm,
    match: match,
    matchingCells: matchingCells,
    applied: applied ?? this.applied,
    applicants: applicants ?? this.applicants,
    newApplicants: newApplicants ?? this.newApplicants,
  );

  factory Post.fromRow(Map<String, dynamic> r) => Post(
    id: r['id'] as String,
    employerId: r['employer_id'] as String? ?? '',
    employerName: r['employer_name'] as String? ?? '',
    employerVerified: r['employer_verified'] as bool? ?? false,
    kind: PostKind.values.byName(r['kind'] as String),
    title: r['title'] as String,
    category: PostCategory.values.byName(r['category'] as String),
    paid: r['paid'] as bool,
    payAmount: r['pay_amount'] as int?,
    payUnit: r['pay_unit'] == null
        ? null
        : PayUnit.values.byName(r['pay_unit'] as String),
    schedule: Rows.schedule(r),
    communeId: r['commune_id'] as int,
    address: r['address'] as String,
    places: r['places'] as int,
    acceptedCount: r['accepted_count'] as int? ?? 0,
    skills: Rows.strings(r['skills']),
    languages: Rows.strings(r['languages']),
    description: r['description'] as String,
    status: PostStatus.values.byName(r['status'] as String? ?? 'open'),
    createdAt: DateTime.parse(r['created_at'] as String),
    isPast: r['is_past'] as bool? ?? false,
    distanceKm: (r['distance_km'] as num?)?.toDouble(),
    match: r['match'] as int?,
    matchingCells: r['matching_cells'] as int? ?? 0,
    applied: r['applied'] as bool? ?? false,
    applicants: r['applicants'] as int? ?? 0,
    newApplicants: r['new_applicants'] as int? ?? 0,
  );

  /// Same keys as the database functions return (for the offline cache).
  Map<String, dynamic> toRow() => {
    'id': id,
    'employer_id': employerId,
    'employer_name': employerName,
    'employer_verified': employerVerified,
    'kind': kind.name,
    'title': title,
    'category': category.name,
    'paid': paid,
    'pay_amount': payAmount,
    'pay_unit': payUnit?.name,
    ...Rows.scheduleRow(schedule),
    'commune_id': communeId,
    'address': address,
    'places': places,
    'accepted_count': acceptedCount,
    'skills': skills,
    'languages': languages,
    'description': description,
    'status': status.name,
    'created_at': createdAt.toIso8601String(),
    'is_past': isPast,
    'distance_km': distanceKm,
    'match': match,
    'matching_cells': matchingCells,
    'applied': applied,
    'applicants': applicants,
    'new_applicants': newApplicants,
  };
}

/// What the student feed (B4) shows: one kind, « Pour toi » (sorted by match,
/// posts outside the free slots hidden) or « Tout » (newest first), an
/// optional category and a search text.
@immutable
class FeedQuery {
  const FeedQuery({
    required this.kind,
    this.forYou = true,
    this.category,
    this.search = '',
  });

  final PostKind kind;
  final bool forYou;
  final PostCategory? category;
  final String search;

  FeedQuery copyWith({
    PostKind? kind,
    bool? forYou,
    PostCategory? Function()? category,
    String? search,
  }) => FeedQuery(
    kind: kind ?? this.kind,
    forYou: forYou ?? this.forYou,
    category: category == null ? this.category : category(),
    search: search ?? this.search,
  );

  /// Key for the offline cache.
  String get cacheKey =>
      '${kind.name}|$forYou|${category?.name ?? ''}|${search.trim()}';

  @override
  bool operator ==(Object other) =>
      other is FeedQuery &&
      other.kind == kind &&
      other.forYou == forYou &&
      other.category == category &&
      other.search == search;

  @override
  int get hashCode => Object.hash(kind, forYou, category, search);
}

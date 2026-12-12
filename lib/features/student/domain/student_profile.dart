import 'package:flutter/foundation.dart';

import '../../../core/backend/rows.dart';
import '../../../core/matching/week_grid.dart';

/// B3 "Type de travail".
enum WorkType {
  partTime('part_time'),
  fullTime('full_time'),
  contract('contract');

  const WorkType(this.db);

  final String db;

  static WorkType fromDb(String v) => values.firstWhere((t) => t.db == v);
}

/// A student's profile (B1–B3 and « Mes disponibilités »). University, field
/// and skills hold catalogue keys or `~typed text` (see `Catalog`).
@immutable
class StudentProfile {
  const StudentProfile({
    required this.fullName,
    required this.university,
    required this.field,
    required this.year,
    required this.communeId,
    required this.phone,
    this.languages = const {},
    this.bio = '',
    this.skills = const [],
    this.workTypes = const {},
    this.availability = const WeekGrid(),
    this.onboarded = false,
    this.visibleToEmployers = true,
  });

  final String fullName;
  final String university;
  final String field;

  /// `Catalog.studyYears` key.
  final String year;
  final int communeId;

  /// +213XXXXXXXXX — shown to an employer only once they accept.
  final String phone;
  final Set<String> languages;
  final String bio;
  final List<String> skills;
  final Set<WorkType> workTypes;
  final WeekGrid availability;
  final bool onboarded;

  /// C8: employers may see this student among « Candidats suggérés »
  /// (D2 « Visible par les employeurs », on by default).
  final bool visibleToEmployers;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  StudentProfile copyWith({
    String? fullName,
    String? university,
    String? field,
    String? year,
    int? communeId,
    String? phone,
    Set<String>? languages,
    String? bio,
    List<String>? skills,
    Set<WorkType>? workTypes,
    WeekGrid? availability,
    bool? onboarded,
    bool? visibleToEmployers,
  }) => StudentProfile(
    fullName: fullName ?? this.fullName,
    university: university ?? this.university,
    field: field ?? this.field,
    year: year ?? this.year,
    communeId: communeId ?? this.communeId,
    phone: phone ?? this.phone,
    languages: languages ?? this.languages,
    bio: bio ?? this.bio,
    skills: skills ?? this.skills,
    workTypes: workTypes ?? this.workTypes,
    availability: availability ?? this.availability,
    onboarded: onboarded ?? this.onboarded,
    visibleToEmployers: visibleToEmployers ?? this.visibleToEmployers,
  );

  /// Columns of `student_profiles` (the phone lives in `profiles`).
  Map<String, dynamic> toRow() => {
    'full_name': fullName.trim(),
    'university': university,
    'field_of_study': field,
    'study_year': year,
    'commune_id': communeId,
    'languages': languages.toList(),
    'bio': bio.trim(),
    'skills': skills,
    'work_types': [for (final t in workTypes) t.db],
    'availability': availability.bits,
    'onboarded': onboarded,
    'visible_to_employers': visibleToEmployers,
  };

  factory StudentProfile.fromRow(Map<String, dynamic> r, {String? phone}) =>
      StudentProfile(
        fullName: r['full_name'] as String,
        university: r['university'] as String,
        field: r['field_of_study'] as String,
        year: r['study_year'] as String,
        communeId: r['commune_id'] as int,
        phone: phone ?? (r['phone'] as String? ?? ''),
        languages: Rows.strings(r['languages']).toSet(),
        bio: r['bio'] as String? ?? '',
        skills: Rows.strings(r['skills']),
        workTypes: {
          for (final t in Rows.strings(r['work_types'])) WorkType.fromDb(t),
        },
        availability: WeekGrid(r['availability'] as int? ?? 0),
        onboarded: r['onboarded'] as bool? ?? false,
        visibleToEmployers: r['visible_to_employers'] as bool? ?? true,
      );
}

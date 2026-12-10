import 'package:flutter/widgets.dart';

import '../../../core/catalog/catalog.dart';
import '../../../core/geo/geo.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/formatters.dart';
import '../../applications/domain/application.dart';
import '../../student/domain/student_profile.dart';

/// One line of the « Expérience » or « Bénévolat » section.
@immutable
class CvExperience {
  const CvExperience({
    required this.title,
    this.place = '',
    this.period = '',
    this.viaApp = false,
    this.volunteer = false,
  });

  factory CvExperience.fromJson(Map<String, dynamic> j) => CvExperience(
    title: j['title'] as String? ?? '',
    place: j['place'] as String? ?? '',
    period: j['period'] as String? ?? '',
    volunteer: j['volunteer'] as bool? ?? false,
  );

  final String title;
  final String place;
  final String period;

  /// Found through DebrJournya (an accepted application): « via DebrJournya ».
  final bool viaApp;
  final bool volunteer;

  Map<String, dynamic> toJson() => {
    'title': title,
    'place': place,
    'period': period,
    'volunteer': volunteer,
  };

  @override
  bool operator ==(Object other) =>
      other is CvExperience &&
      other.title == title &&
      other.place == place &&
      other.period == period &&
      other.viaApp == viaApp &&
      other.volunteer == volunteer;

  @override
  int get hashCode => Object.hash(title, place, period, viaApp, volunteer);
}

/// What only the CV has, kept on the phone (never sent to the server):
/// the summary if changed, experiences added by hand, certificates and
/// interests, the CV's language.
@immutable
class CvExtras {
  const CvExtras({
    this.summary,
    this.experiences = const [],
    this.interests = '',
    this.language,
  });

  factory CvExtras.fromJson(Map<String, dynamic> j) => CvExtras(
    summary: j['summary'] as String?,
    experiences: [
      for (final e in (j['experiences'] as List? ?? const []))
        CvExperience.fromJson(Map<String, dynamic>.from(e as Map)),
    ],
    interests: j['interests'] as String? ?? '',
    language: j['language'] as String?,
  );

  /// Null: the profile's bio.
  final String? summary;
  final List<CvExperience> experiences;
  final String interests;

  /// `fr` / `ar`; null: the app's language.
  final String? language;

  Map<String, dynamic> toJson() => {
    'summary': ?summary,
    'experiences': [for (final e in experiences) e.toJson()],
    'interests': interests,
    'language': ?language,
  };

  CvExtras copyWith({
    String? summary,
    List<CvExperience>? experiences,
    String? interests,
    String? language,
  }) => CvExtras(
    summary: summary ?? this.summary,
    experiences: experiences ?? this.experiences,
    interests: interests ?? this.interests,
    language: language ?? this.language,
  );
}

/// The CV ready to draw (E3) or print (E4), in one language.
@immutable
class CvContent {
  const CvContent({
    required this.language,
    required this.name,
    required this.contactParts,
    required this.headline,
    required this.summary,
    required this.educationTitle,
    required this.educationDetail,
    required this.experiences,
    required this.volunteering,
    required this.skills,
    required this.languages,
    required this.interests,
  });

  /// `fr` or `ar` (right to left).
  final String language;
  final String name;

  /// Commune, phone, e-mail; only the commune for an employer who hasn't
  /// accepted the student (CLAUDE.md §3).
  final List<String> contactParts;

  /// « Batna · 0661 23 45 67 · mail »
  String get contact => contactParts.join(' · ');

  /// « Master 1 Informatique » (under the name in small previews).
  final String headline;
  final String summary;
  final String educationTitle;
  final String educationDetail;
  final List<CvExperience> experiences;
  final List<CvExperience> volunteering;
  final String skills;
  final String languages;
  final String interests;

  bool get rtl => language == 'ar';

  String get initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
  }

  /// `CV-Yasmine-Belkacem.pdf`
  String get fileName {
    final slug = name
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '')
        .replaceAll(RegExp(r'\s+'), '-');
    return 'CV-${slug.isEmpty ? 'DebrJournya' : slug}.pdf';
  }

  /// Builds the CV of [profile] in the language of [l].
  ///
  /// [apps] are the student's own applications: the accepted ones that
  /// started become experiences « via DebrJournya » (unpaid events go under
  /// « Bénévolat »). [forEmployer] leaves out the phone and e-mail.
  static CvContent build({
    required AppLocalizations l,
    required StudentProfile profile,
    required String email,
    required List<MyApplication> apps,
    required CvExtras extras,
    required Geo geo,
    required DateTime now,
    bool forEmployer = false,
  }) {
    final lang = l.localeName.startsWith('ar') ? 'ar' : 'fr';
    final place = geo.commune(profile.communeId)?.name(lang) ?? '';
    final contact = [
      place,
      if (!forEmployer && profile.phone.isNotEmpty) Fmt.phone(profile.phone),
      if (!forEmployer && email.isNotEmpty) email,
    ].where((s) => s.isNotEmpty).toList();
    final year = Catalog.labelOf(Catalog.studyYears, profile.year, lang);
    final field = Catalog.labelOf(Catalog.fields, profile.field, lang);
    final school = Catalog.labelOf(
      Catalog.universities,
      profile.university,
      lang,
    );
    final headline = [year, field].where((s) => s.isNotEmpty).join(' ');

    final fromApp = <CvExperience>[];
    for (final a in experiencesFrom(apps, now)) {
      final period = a.schedule.dateStart != null
          ? Fmt.monthYear(l, a.schedule.dateEnd ?? a.schedule.dateStart!)
          : l.cvSince(Fmt.monthYear(l, a.decidedAt ?? a.createdAt));
      fromApp.add(
        CvExperience(
          title: a.title,
          place: a.employerName,
          period: period,
          viaApp: true,
          volunteer: !a.paid,
        ),
      );
    }
    final all = [...fromApp, ...extras.experiences];
    return CvContent(
      language: lang,
      name: profile.fullName.trim(),
      contactParts: contact,
      headline: headline,
      summary: (extras.summary ?? profile.bio).trim(),
      educationTitle: headline,
      educationDetail: [
        school,
        l.cvOngoing,
      ].where((s) => s.isNotEmpty).join(' · '),
      experiences: [
        for (final e in all)
          if (!e.volunteer) e,
      ],
      volunteering: [
        for (final e in all)
          if (e.volunteer) e,
      ],
      skills: [for (final s in profile.skills) Catalog.skill(s, lang)]
          .join(' · '),
      languages: [
        for (final c in Catalog.languages)
          if (profile.languages.contains(c.key)) c.label(lang),
      ].join(' · '),
      interests: extras.interests.trim(),
    );
  }

  /// Accepted applications whose post has started: one-day posts once the
  /// day has come, recurring ones from their acceptance. (Until shifts are
  /// marked done, F8, acceptance stands for it.)
  static List<MyApplication> experiencesFrom(
    List<MyApplication> apps,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (final a in apps)
        if (a.status == ApplicationStatus.accepted &&
            (a.schedule.dateStart == null ||
                !a.schedule.dateStart!.isAfter(today)))
          a,
    ];
  }
}

/// E1: what is filled in, out of five parts.
@immutable
class CvProgress {
  const CvProgress({
    required this.personal,
    required this.education,
    required this.experiences,
    required this.skills,
    required this.interests,
  });

  factory CvProgress.of(
    StudentProfile p,
    CvExtras extras,
    int appExperiences,
  ) => CvProgress(
    personal: p.fullName.trim().isNotEmpty && p.phone.isNotEmpty,
    education: p.university.isNotEmpty && p.field.isNotEmpty,
    experiences: appExperiences + extras.experiences.length,
    skills: p.skills.isNotEmpty,
    interests: extras.interests.trim().isNotEmpty,
  );

  final bool personal;
  final bool education;
  final int experiences;
  final bool skills;
  final bool interests;

  int get percent {
    final done = [
      personal,
      education,
      experiences > 0,
      skills,
      interests,
    ].where((d) => d).length;
    return (done * 100 / 5).round();
  }
}

import 'dart:io';

import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/core/matching/schedule.dart';
import 'package:debrjournya/core/matching/week_grid.dart';
import 'package:debrjournya/features/applications/domain/application.dart';
import 'package:debrjournya/features/cv/cv_pdf.dart';
import 'package:debrjournya/features/cv/domain/cv.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/student/domain/student_profile.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const yasmine = StudentProfile(
  fullName: 'Yasmine Belkacem',
  university: 'batna2',
  field: 'cs',
  year: 'm1',
  communeId: 123,
  phone: '+213661234567',
  languages: {'ar', 'fr'},
  bio: 'À l’aise avec le public, ponctuelle.',
  skills: ['service', 'excel'],
  availability: WeekGrid(),
);

MyApplication app(
  String title, {
  ApplicationStatus status = ApplicationStatus.accepted,
  bool paid = true,
  Schedule? schedule,
}) => MyApplication(
  id: title,
  postId: 'p-$title',
  status: status,
  createdAt: DateTime(2026, 10, 1),
  decidedAt: DateTime(2026, 10, 3),
  title: title,
  kind: paid ? PostKind.mission : PostKind.event,
  employerId: 'e',
  employerName: 'Café Ezzahra',
  paid: paid,
  payAmount: paid ? 1500 : null,
  payUnit: paid ? PayUnit.service : null,
  schedule:
      schedule ??
      Schedule.once(date: DateTime(2026, 10, 20), start: 480, end: 840),
  communeId: 123,
  address: 'Batna',
);

void main() {
  final fr = lookupAppLocalizations(const Locale('fr'));
  final ar = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 11, 5, 10);

  final apps = [
    app('Serveuse, mariage'),
    app('Marathon de Batna', paid: false),
    app(
      'Pas encore',
      schedule: Schedule.once(
        date: DateTime(2026, 12, 1),
        start: 480,
        end: 600,
      ),
    ),
    app('Refusée', status: ApplicationStatus.declined),
    app(
      'Tutorat',
      schedule: const Schedule.recurring(days: 3, start: 1080, end: 1200),
    ),
  ];
  const extras = CvExtras(
    experiences: [
      CvExperience(
        title: 'Soutien scolaire en maths',
        place: 'Cours particuliers',
        period: '2024 – 2026',
      ),
    ],
    interests: 'Permis B, secourisme',
  );

  CvContent build(AppLocalizations l, {bool forEmployer = false}) =>
      CvContent.build(
        l: l,
        profile: yasmine,
        email: 'yasmine.b@mail.dz',
        apps: apps,
        extras: extras,
        geo: testGeo,
        now: now,
        forEmployer: forEmployer,
      );

  test('accepted, started posts become experiences; unpaid → Bénévolat', () {
    final cv = build(fr);
    expect(cv.experiences.map((e) => e.title), [
      'Serveuse, mariage',
      'Tutorat',
      'Soutien scolaire en maths',
    ]);
    expect(cv.experiences.first.viaApp, isTrue);
    expect(cv.experiences.first.period, 'oct. 2026');
    expect(cv.experiences[1].period, startsWith('depuis'));
    expect(cv.experiences.last.viaApp, isFalse);
    expect(cv.volunteering.single.title, 'Marathon de Batna');
  });

  test(
    'header: own CV has phone and e-mail, the employer one only the place',
    () {
      final own = build(fr);
      expect(own.contact, contains('0661 23 45 67'));
      expect(own.contact, contains('yasmine.b@mail.dz'));
      final theirs = build(fr, forEmployer: true);
      expect(theirs.contact, isNot(contains('0661')));
      expect(theirs.contact, isNot(contains('@')));
      expect(theirs.contact, isNotEmpty);
      expect(own.initials, 'YB');
      expect(own.fileName, 'CV-Yasmine-Belkacem.pdf');
    },
  );

  test('summary: the bio unless changed on the CV', () {
    expect(build(fr).summary, yasmine.bio);
    final changed = CvContent.build(
      l: fr,
      profile: yasmine,
      email: '',
      apps: const [],
      extras: const CvExtras(summary: 'Autre résumé'),
      geo: testGeo,
      now: now,
    );
    expect(changed.summary, 'Autre résumé');
    expect(changed.experiences, isEmpty);
  });

  test('Arabic CV: right to left, Arabic labels', () {
    final cv = build(ar);
    expect(cv.rtl, isTrue);
    expect(cv.languages, contains('العربية'));
  });

  test('progress out of five parts', () {
    expect(CvProgress.of(yasmine, const CvExtras(), 0).percent, 60);
    expect(CvProgress.of(yasmine, extras, 2).percent, 100);
  });

  test('extras survive JSON', () {
    final back = CvExtras.fromJson(extras.copyWith(language: 'ar').toJson());
    expect(back.experiences, extras.experiences);
    expect(back.interests, extras.interests);
    expect(back.language, 'ar');
    expect(back.summary, isNull);
  });

  testWidgets('the PDF is made on the phone (FR and AR)', (tester) async {
    final fonts = await tester.runAsync(CvFonts.load);
    for (final (l, name) in [(fr, 'fr'), (ar, 'ar')]) {
      final pdf = (await tester.runAsync(
        () => buildCvPdf(build(l), l, fonts!),
      ))!;
      final bytes = pdf.bytes;
      expect(pdf.pages, 1);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(10000));
      final out = Platform.environment['CV_PDF_OUT'];
      if (out != null) File('$out/cv_$name.pdf').writeAsBytesSync(bytes);
    }
  });
}

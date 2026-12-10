import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/clock.dart';
import '../../../core/geo/geo.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../applications/data/application_repository.dart';
import '../../applications/domain/application.dart';
import '../../auth/data/auth_repository.dart';
import '../../student/domain/student_profile.dart';
import '../../student/student_draft.dart';
import '../domain/cv.dart';
import 'cv_store.dart';

/// What the CV is made from: the student's profile (null until it is set
/// up) and their applications (empty offline: the CV still opens).
@immutable
class CvSource {
  const CvSource(this.profile, this.apps);

  final StudentProfile? profile;
  final List<MyApplication> apps;
}

final cvSourceProvider = FutureProvider<CvSource>((ref) async {
  final profile = await ref.watch(myStudentProfileProvider.future);
  var apps = const <MyApplication>[];
  try {
    apps = (await ref.watch(myApplicationsProvider.future)).apps;
  } on Object {
    // No list yet and offline: the CV without « via DebrJournya » lines.
  }
  return CvSource(profile != null && profile.onboarded ? profile : null, apps);
});

/// The CV's language: the one picked on E3, else the app's. [listen]
/// false reads it once (in a tap handler, outside `build`).
String cvLanguage(WidgetRef ref, BuildContext context, {bool listen = true}) =>
    (listen ? ref.watch(cvExtrasProvider) : ref.read(cvExtrasProvider))
        .language ??
    (Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'fr');

/// The student's own CV (with phone and e-mail) in [language].
CvContent ownCv(
  WidgetRef ref,
  StudentProfile profile,
  List<MyApplication> apps,
  String language,
) => CvContent.build(
  l: lookupAppLocalizations(Locale(language)),
  profile: profile,
  email: ref.watch(authRepositoryProvider).currentUser?.email ?? '',
  apps: apps,
  extras: ref.watch(cvExtrasProvider),
  geo: ref.watch(geoProvider),
  now: ref.watch(clockProvider)(),
);

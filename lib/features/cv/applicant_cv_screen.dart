import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend/clock.dart';
import '../../core/geo/geo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/load_failure.dart';
import '../../core/widgets/loading_dots.dart';
import '../../core/widgets/top_bar.dart';
import '../applications/data/application_repository.dart';
import '../applications/domain/application.dart';
import '../student/domain/student_profile.dart';
import 'cv_widgets.dart';
import 'domain/cv.dart';

/// F6: the CV a student joined to an application, as the employer sees it
/// (opened from C7 « Voir »). Drawn on the employer's phone from what C7
/// already shows: no phone, no e-mail, nothing kept only on the student's
/// phone.
class ApplicantCvScreen extends ConsumerWidget {
  const ApplicantCvScreen({
    super.key,
    required this.applicationId,
    required this.onBack,
  });

  final String applicationId;
  final VoidCallback onBack;

  /// The CV of [a] in [language], without contact details.
  static CvContent contentOf(
    Applicant a,
    String language,
    Geo geo,
    DateTime now,
  ) => CvContent.build(
    l: lookupAppLocalizations(Locale(language)),
    profile: StudentProfile(
      fullName: a.fullName,
      university: a.university,
      field: a.field,
      year: a.year,
      communeId: a.communeId,
      phone: '',
      languages: a.languages.toSet(),
      bio: a.bio,
      skills: a.skills,
      onboarded: true,
    ),
    email: '',
    apps: const [],
    extras: const CvExtras(),
    geo: geo,
    now: now,
    forEmployer: true,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(applicantsProvider(null));
    final a = list.value?.where((x) => x.id == applicationId).firstOrNull;

    final Widget body;
    if (a != null) {
      body = SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.page,
          Space.lg,
          Space.page,
          Space.xxl,
        ),
        child: CvSheet(
          cv: contentOf(
            a,
            a.cvLanguage ?? 'fr',
            ref.watch(geoProvider),
            ref.watch(clockProvider)(),
          ),
        ),
      );
    } else if (list.hasValue) {
      body = Center(
        child: Text(
          l.c7NotFound,
          style: context.type.stateText,
          textAlign: TextAlign.center,
        ),
      );
    } else if (list.hasError) {
      body = Center(
        child: LoadFailure(
          error: list.error!,
          onRetry: () => ref.invalidate(applicantsProvider(null)),
        ),
      );
    } else {
      body = const Center(child: LoadingDots());
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TopBar(
              title: a == null ? l.cvAttached : l.c7CvTitle(a.fullName),
              onBack: onBack,
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/success_page.dart';

/// B9 « Candidature envoyée ! »: on to B10 or back to the feed.
class AppliedScreen extends StatelessWidget {
  const AppliedScreen({
    super.key,
    required this.employerName,
    required this.onSeeApplications,
    required this.onKeepLooking,
  });

  final String employerName;
  final VoidCallback onSeeApplications;
  final VoidCallback onKeepLooking;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SuccessPage(
      title: l.b9DoneTitle,
      text: l.b9DoneText(employerName),
      actionLabel: l.b9DoneSeeAll,
      onAction: onSeeApplications,
      linkLabel: l.b9DoneKeepLooking,
      onLink: onKeepLooking,
    );
  }
}

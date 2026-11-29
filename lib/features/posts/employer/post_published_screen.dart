import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/success_page.dart';

/// F · Succès after publishing: « Voir mon annonce » (C5) or back to C4.
class PostPublishedScreen extends StatelessWidget {
  const PostPublishedScreen({
    super.key,
    required this.onViewPost,
    required this.onHome,
  });

  final VoidCallback onViewPost;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SuccessPage(
      title: l.publishedTitle,
      text: l.publishedText,
      actionLabel: l.publishedView,
      onAction: onViewPost,
      linkLabel: l.publishedHome,
      onLink: onHome,
    );
  }
}

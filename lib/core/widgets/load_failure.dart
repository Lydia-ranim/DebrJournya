import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../backend/errors.dart';
import '../l10n/app_localizations.dart';
import 'app_button.dart';
import 'state_view.dart';

/// A list or page that could not load: « Pas de connexion » when offline,
/// else « Oups, ça n’a pas marché », with « Réessayer » (F states).
class LoadFailure extends StatelessWidget {
  const LoadFailure({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final offline = error is NoConnectionException;
    return StateView(
      badge: StateTile(
        icon: offline ? LucideIcons.wifiOff : LucideIcons.circleAlert,
        tone: offline ? StateTone.neutral : StateTone.red,
      ),
      title: offline ? l.offlineTitle : l.errorTitle,
      text: offline ? l.offlineText : l.errorText,
      action: AppButton(
        label: l.commonRetry,
        icon: LucideIcons.refreshCw,
        onPressed: onRetry,
      ),
    );
  }
}

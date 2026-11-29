import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/state_view.dart';

/// A tab that is not built yet (« Alertes », « Mon CV »): « Bientôt
/// disponible » and what to use meanwhile.
class SoonTab extends StatelessWidget {
  const SoonTab({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: StateView(
            badge: StateTile(icon: icon, tone: StateTone.blue),
            title: AppLocalizations.of(context).soonTitle,
            text: text,
          ),
        ),
      ),
    );
  }
}

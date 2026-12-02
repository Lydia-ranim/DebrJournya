import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/bottom_nav.dart';
import 'brand_frame.dart';

/// The employer's home: [child] (the current tab) above the bottom
/// navigation Annonces · Candidats · Alertes · Entreprise.
class EmployerShell extends StatelessWidget {
  const EmployerShell({
    super.key,
    required this.index,
    required this.onTab,
    required this.child,
  });

  final int index;
  final ValueChanged<int> onTab;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: BrandFrame(child: child),
      bottomNavigationBar: AppNavBar(
        index: index,
        onTap: onTab,
        items: [
          NavItem(LucideIcons.list, l.navPosts),
          NavItem(LucideIcons.users, l.navCandidates),
          NavItem(LucideIcons.bell, l.navAlerts),
          NavItem(LucideIcons.building2, l.navCompany),
        ],
      ),
    );
  }
}

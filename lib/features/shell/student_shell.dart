import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/bottom_nav.dart';
import 'brand_frame.dart';

/// Student tabs: Accueil · Candidatures · Mon CV · Profil.
class StudentShell extends StatelessWidget {
  const StudentShell({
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
          NavItem(LucideIcons.house, l.navHome),
          NavItem(LucideIcons.briefcase, l.navApplications),
          NavItem(LucideIcons.fileText, l.navCv),
          NavItem(LucideIcons.user, l.navProfile),
        ],
      ),
    );
  }
}

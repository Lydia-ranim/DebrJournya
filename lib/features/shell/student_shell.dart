import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/bottom_nav.dart';
import '../applications/data/application_repository.dart';
import '../applications/data/decision_alerts.dart';
import 'brand_frame.dart';

/// Student tabs: Accueil · Candidatures · Mon CV · Profil. « Candidatures »
/// counts the decisions not seen yet (F6); being on that tab sees them.
class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({
    super.key,
    required this.index,
    required this.onTab,
    required this.child,
  });

  /// The « Candidatures » tab.
  static const applicationsTab = 1;

  final int index;
  final ValueChanged<int> onTab;
  final Widget child;

  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(
      myApplicationsProvider,
      (_, _) => _see(),
      fireImmediately: true,
    );
  }

  @override
  void didUpdateWidget(StudentShell old) {
    super.didUpdateWidget(old);
    if (widget.index != old.index) {
      _see();
    }
  }

  /// On the tab, or the first list ever loaded: nothing new to count.
  /// After the frame: providers can't change while widgets are built.
  void _see() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _seeNow();
  });

  void _seeNow() {
    final apps = ref.read(myApplicationsProvider).value?.apps;
    if (apps == null) return;
    if (widget.index == StudentShell.applicationsTab ||
        ref.read(decisionsSeenProvider) == null) {
      ref.read(decisionsSeenProvider.notifier).markSeen(apps);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final unseen = ref.watch(unseenDecisionsProvider);
    return Scaffold(
      body: BrandFrame(child: widget.child),
      bottomNavigationBar: AppNavBar(
        index: widget.index,
        onTap: widget.onTab,
        items: [
          NavItem(LucideIcons.house, l.navHome),
          NavItem(
            LucideIcons.briefcase,
            l.navApplications,
            badge: unseen,
            badgeLabel: l.navApplicationsNew(unseen),
          ),
          NavItem(LucideIcons.fileText, l.navCv),
          NavItem(LucideIcons.user, l.navProfile),
        ],
      ),
    );
  }
}

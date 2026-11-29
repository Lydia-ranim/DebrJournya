import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import 'round_icon_button.dart';

/// Screen top bar: round back button at the start, centred title, optional
/// action at the end (B1 « Plus tard »). Measured on B1–B3.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.title, this.onBack, this.action});

  final String? title;
  final VoidCallback? onBack;
  final Widget? action;

  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 16, 12, 0);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: _padding,
      child: SizedBox(
        height: Sizes.roundButton,
        child: NavigationToolbar(
          leading: onBack == null
              ? null
              : RoundIconButton(
                  icon: LucideIcons.chevronLeftDir,
                  tooltip: l.commonBack,
                  onPressed: onBack,
                ),
          middle: title == null
              ? null
              : Semantics(
                  header: true,
                  child: Text(
                    title!,
                    style: context.type.topTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
          trailing: action,
          middleSpacing: Space.sm,
        ),
      ),
    );
  }
}

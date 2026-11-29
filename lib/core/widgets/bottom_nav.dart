import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// One tab of an [AppNavBar].
class NavItem {
  const NavItem(this.icon, this.label);

  final IconData icon;
  final String label;
}

/// The bottom navigation of the two homes (student, employer): an icon in a
/// pill above each label; the current tab's pill is eucalyptus.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  static const _padding = EdgeInsetsDirectional.fromSTEB(8, 11, 8, 13);
  static const _pill = Size(55.5, 32);
  static const _icon = 20.0;
  static const _labelGap = 5.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: _padding,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: items[i].label,
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => onTap(i),
                      containedInkWell: true,
                      highlightShape: BoxShape.rectangle,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: _pill.width,
                            height: _pill.height,
                            decoration: ShapeDecoration(
                              color: i == index
                                  ? c.greenTile
                                  : c.surface.withValues(alpha: 0),
                              shape: const StadiumBorder(),
                            ),
                            child: Icon(
                              items[i].icon,
                              size: _icon,
                              color: i == index
                                  ? c.textPrimary
                                  : c.textSecondary,
                            ),
                          ),
                          const SizedBox(height: _labelGap),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: i == index
                                ? type.navLabelActive
                                : type.navLabel,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

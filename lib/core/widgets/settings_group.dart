import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../text/direction.dart';
import '../theme/app_colors.dart';
import '../theme/tokens.dart';
import 'app_card.dart';
import 'icon_tile.dart';
import 'loading_dots.dart';

/// A card of rows split by thin lines (D2 « Préférences », « Se déconnecter /
/// Supprimer mon compte »).
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final line = context.colors.line;
    return AppCard(
      radius: Radii.box,
      // The card's border is painted over its content: keep the rows inside.
      padding: const EdgeInsets.all(Sizes.border),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0)
              Divider(
                height: Sizes.border,
                thickness: Sizes.border,
                color: line,
              ),
            child,
          ],
        ],
      ),
    );
  }
}

/// One row: icon tile, label, then the current [value] and a chevron. A
/// [danger] row (« Supprimer mon compte ») is red and has no chevron; [busy]
/// shows the loader in its place. No [onTap]: disabled. A [detail] is a
/// second line under the label (an e-mail address, kept left to right).
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.detail,
    this.chevron = true,
    this.danger = false,
    this.busy = false,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? value;
  final String? detail;
  final bool chevron;
  final bool danger;
  final bool busy;

  /// Shown at the end instead of the chevron (a switch).
  final Widget? trailing;

  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14);
  static const _icon = 18.0;
  static const _tileToLabel = 14.0;
  static const _labelToValue = 8.0;
  static const _valueToChevron = 6.0;
  static const _chevron = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final ink = danger ? c.danger : c.textPrimary;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: _padding,
          child: Row(
            children: [
              IconTile(
                color: danger ? c.dangerSoft : c.greenSoft,
                size: Sizes.rowTile,
                radius: Radii.rowTile,
                child: Icon(icon, size: _icon, color: ink),
              ),
              const SizedBox(width: _tileToLabel),
              Expanded(
                child: detail == null
                    ? Text(label, style: type.action.copyWith(color: ink))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: type.action.copyWith(color: ink)),
                          Text(
                            detail!,
                            style: type.meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: textDirectionOf(detail!),
                          ),
                        ],
                      ),
              ),
              if (value != null) ...[
                const SizedBox(width: _labelToValue),
                Text(value!, style: type.buttonSmall),
              ],
              if (busy)
                LoadingDots(colors: [ink, ink, ink])
              else if (trailing case final t?) ...[
                const SizedBox(width: _labelToValue),
                t,
              ] else if (chevron && !danger) ...[
                const SizedBox(width: _valueToChevron),
                Icon(
                  LucideIcons.chevronRightDir,
                  size: _chevron,
                  color: c.textSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

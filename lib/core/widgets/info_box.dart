import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// Soft blue box with an icon and a short text (B3 « Ton choix : … »).
/// [green] makes it the soft green box with a border (C3 Aperçu count).
class InfoBox extends StatelessWidget {
  const InfoBox({
    super.key,
    required this.icon,
    required this.child,
    this.green = false,
    this.iconSize = _icon,
    this.padding = _padding,
  });

  final IconData icon;
  final Widget child;
  final bool green;
  final double iconSize;
  final EdgeInsetsGeometry padding;

  static const _padding = EdgeInsetsDirectional.fromSTEB(17, 14, 18, 14);
  static const _icon = 15.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: green ? c.greenSoft : c.infoSoft,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.field)),
        border: green ? Border.all(color: c.line) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: iconSize, color: c.textPrimary),
          const SizedBox(width: _gap),
          Expanded(child: child),
        ],
      ),
    );
  }
}

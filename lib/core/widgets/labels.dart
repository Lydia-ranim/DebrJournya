import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// Upper-case group label ("TYPE DE TRAVAIL", "SERVICE").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text.toUpperCase(), style: context.type.section),
  );
}

/// Small rounded label ("5 / 10", "87%", « Envoyée »). Neutral green by
/// default; pass [background] / [foreground] for status colours.
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.background,
    this.foreground,
    this.icon,
    this.border,
    this.height = _height,
    this.textStyle,
  });

  /// Defaults to `context.type.chipSmall`.
  final TextStyle? textStyle;

  final String text;
  final Color? background;
  final Color? foreground;
  final Color? border;
  final IconData? icon;

  /// Minimum height (23 pt; C5's pills are 28).
  final double height;

  static const _height = 23.0;
  static const _padding = EdgeInsetsDirectional.symmetric(horizontal: 10);
  static const _icon = 13.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = foreground ?? c.textPrimary;
    return Container(
      constraints: BoxConstraints(minHeight: height),
      padding: _padding,
      decoration: ShapeDecoration(
        color: background ?? c.greenSoft,
        shape: StadiumBorder(
          side: border == null ? BorderSide.none : BorderSide(color: border!),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: _icon, color: fg),
            const SizedBox(width: Space.xs),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (textStyle ?? context.type.chipSmall).copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

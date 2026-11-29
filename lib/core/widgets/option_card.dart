import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// Round tick at the end of an option: filled with a check when selected,
/// an empty ring otherwise (B3).
class CheckCircle extends StatelessWidget {
  const CheckCircle({super.key, required this.selected});

  final bool selected;

  static const _size = 25.0;
  static const _icon = 14.0;
  static const _ring = 1.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.primary : null,
        border: selected
            ? null
            : Border.all(color: c.fieldBorder, width: _ring),
      ),
      child: selected
          ? Icon(LucideIcons.check, size: _icon, color: c.onPrimary)
          : null,
    );
  }
}

/// The outline every selectable card shares: soft green with a dark 2-pt
/// border when selected, white with a thin border otherwise.
ShapeDecoration selectableDecoration(AppColors c, {required bool selected}) =>
    ShapeDecoration(
      color: selected ? c.greenSoft : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(Radii.tile)),
        side: selected
            ? BorderSide(color: c.primary, width: 1.5)
            : BorderSide(color: c.line),
      ),
    );

/// A full-width choice with an icon, a title, a description and a
/// [CheckCircle] (B3 « Type de travail »).
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback? onTap;

  static const _padding = EdgeInsetsDirectional.fromSTEB(18, 16, 18, 16);
  static const _titleToText = 2.5;
  static const _tile = 46.0;
  static const _tileRadius = 12.0;
  static const _icon = 22.0;
  static const _gap = 13.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.tile)),
          child: Ink(
            decoration: selectableDecoration(c, selected: selected),
            child: Padding(
              padding: _padding,
              child: Row(
                children: [
                  Container(
                    width: _tile,
                    height: _tile,
                    decoration: BoxDecoration(
                      color: selected ? null : c.greenSoft,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(_tileRadius),
                      ),
                    ),
                    child: Icon(icon, size: _icon, color: c.textPrimary),
                  ),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: type.optionTitle),
                        const SizedBox(height: _titleToText),
                        Text(description, style: type.optionText),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  CheckCircle(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A square choice: icon and [CheckCircle] on top, title and a short line
/// under (B3 « Moments préférés »).
class MomentTile extends StatelessWidget {
  const MomentTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  static const _padding = EdgeInsetsDirectional.fromSTEB(18, 17, 17, 17);
  static const _icon = 26.0;
  static const _iconToTitle = 7.5;
  static const _titleToText = 2.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.tile)),
          child: Ink(
            decoration: selectableDecoration(c, selected: selected),
            child: Padding(
              padding: _padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: _icon, color: c.textPrimary),
                      const Spacer(),
                      CheckCircle(selected: selected),
                    ],
                  ),
                  const SizedBox(height: _iconToTitle),
                  Text(title, style: type.optionTitle),
                  const SizedBox(height: _titleToText),
                  Text(subtitle, style: type.optionText),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

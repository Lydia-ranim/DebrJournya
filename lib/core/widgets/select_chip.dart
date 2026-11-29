import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// A pill that toggles (B1 languages, B2 skills): soot with a check when
/// selected, outlined otherwise — with a « + » when [showAdd]. A [leading]
/// icon replaces the check and shows in both states; [check] false drops the
/// check (C4 filters).
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.showAdd = false,
    this.leading,
    this.check = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool showAdd;
  final IconData? leading;
  final bool check;

  static const _height = 35.5;
  static const _icon = 14.0;
  static const _iconGap = 4.5;
  static const _padStart = 14.5;
  static const _padEnd = 15.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.onPrimary : c.textPrimary;
    final icon =
        leading ??
        (selected
            ? (check ? LucideIcons.check : null)
            : (showAdd ? LucideIcons.plus : null));
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.primary : c.surface,
        shape: StadiumBorder(
          side: selected ? BorderSide.none : BorderSide(color: c.fieldBorder),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _height),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: icon == null ? _padEnd : _padStart,
                end: _padEnd,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: _icon, color: fg),
                    const SizedBox(width: _iconGap),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: context.type.chip.copyWith(color: fg),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small soot chip with a « × » (B2 chosen skills); tap removes it.
class RemovableChip extends StatelessWidget {
  const RemovableChip({super.key, required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  static const _height = 26.0;
  static const _padding = EdgeInsetsDirectional.only(start: 10, end: 8);
  static const _icon = 10.0;
  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l.commonRemove(label),
      excludeSemantics: true,
      child: Material(
        color: c.primary,
        shape: const StadiumBorder(),
        child: InkWell(
          onTap: onRemove,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _height),
            child: Padding(
              padding: _padding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: context.type.chipRemovable.copyWith(
                        color: c.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  Icon(LucideIcons.x, size: _icon, color: c.onPrimary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

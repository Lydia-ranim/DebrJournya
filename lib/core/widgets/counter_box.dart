import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// A number between [min] and [max] with − and + buttons, in a field box
/// (C3 « Nombre de personnes »). A button is disabled at its bound.
class CounterBox extends StatelessWidget {
  const CounterBox({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.lessLabel,
    required this.moreLabel,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  /// Accessibility labels (tooltips) of the two buttons.
  final String lessLabel;
  final String moreLabel;

  static const _width = 160.0;
  static const _height = 52.0;
  static const _icon = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget button(IconData icon, String label, int? to) => IconButton(
      tooltip: label,
      onPressed: to == null ? null : () => onChanged(to),
      icon: Icon(icon, size: _icon),
      color: c.textPrimary,
      disabledColor: c.textSecondary.withValues(alpha: 0.35),
    );
    return Container(
      width: _width,
      constraints: const BoxConstraints(minHeight: _height),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.field)),
        border: Border.all(color: c.fieldBorder),
      ),
      child: Row(
        children: [
          button(LucideIcons.minus, lessLabel, value > min ? value - 1 : null),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: context.type.inputPrefix,
              ),
            ),
          ),
          button(LucideIcons.plus, moreLabel, value < max ? value + 1 : null),
        ],
      ),
    );
  }
}

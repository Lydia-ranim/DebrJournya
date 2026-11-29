import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// Initials of a person or a business on a coloured tile (no photos or
/// logos yet): « Café Ezzahra » → « CE ». [circle] for people.
class InitialsTile extends StatelessWidget {
  const InitialsTile({
    super.key,
    required this.name,
    required this.color,
    this.size = 52,
    this.circle = false,
    this.style,
    this.border,
  });

  final String name;
  final Color color;
  final double size;
  final bool circle;

  /// Defaults to a bold text scaled to [size].
  final TextStyle? style;

  /// Thin outline (B9 post summary).
  final Color? border;

  /// First letters of the first two words, upper case.
  static String initialsOf(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2);
    return words.map((w) => w.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textStyle =
        style ??
        context.type.cardTitle.copyWith(
          fontSize: size * 0.38,
          color: c.textPrimary,
        );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          border: border == null
              ? null
              : Border.all(color: border!, width: Sizes.border),
          borderRadius: circle
              ? null
              : BorderRadius.all(Radius.circular(size * 0.3)),
        ),
        child: Text(initialsOf(name), style: textStyle, maxLines: 1),
      ),
    );
  }
}

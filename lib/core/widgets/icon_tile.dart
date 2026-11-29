import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Rounded square tile holding an icon or a short label ("FR", "ع"), or a
/// disc when [circle] (B9 « Dispos correspondantes »).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.color,
    required this.child,
    this.size = Sizes.tile,
    this.circle = false,
    this.radius = Radii.tile,
  });

  final Color color;
  final Widget child;
  final double size;
  final bool circle;

  /// Corner radius of the square ([Radii.rowTile] for small tiles).
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.all(Radius.circular(radius)),
      ),
      child: child,
    );
  }
}

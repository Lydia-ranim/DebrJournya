import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// White strip with a top border holding the main button of a form (B1–B3).
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  static const _top = 15.0;
  static const _bottom = 28.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inset = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          Space.page,
          _top,
          Space.page,
          inset + Space.md > _bottom ? inset + Space.md : _bottom,
        ),
        child: child,
      ),
    );
  }
}

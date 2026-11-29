import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// What every form field shares: bold label above, the box ([child]), and an
/// [error] line with an alert icon under it — or a grey [helper] line.
class FieldFrame extends StatelessWidget {
  const FieldFrame({
    super.key,
    required this.label,
    required this.child,
    this.error,
    this.helper,
    this.labelGap = _labelGap,
  });

  final String label;
  final Widget child;
  final String? error;
  final String? helper;

  /// Space between the label and [child] (a segmented control sits a little
  /// lower than a text box).
  final double labelGap;

  static const _labelGap = 5.5;
  static const _errorGap = 8.0;
  static const _errorIcon = 17.0;
  static const _errorIconGap = 5.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text(label, style: type.fieldLabel)),
        SizedBox(height: labelGap),
        child,
        if (error != null) ...[
          const SizedBox(height: _errorGap),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  LucideIcons.circleAlert,
                  size: _errorIcon,
                  color: c.danger,
                ),
                const SizedBox(width: _errorIconGap),
                Expanded(
                  child: Text(
                    error!,
                    style: type.caption.copyWith(color: c.danger),
                  ),
                ),
              ],
            ),
          ),
        ] else if (helper != null) ...[
          const SizedBox(height: _errorGap),
          Text(helper!, style: type.caption),
        ],
      ],
    );
  }
}

/// The 52-pt white box with a thin border (red with an error).
class FieldBox extends StatelessWidget {
  const FieldBox({
    super.key,
    required this.child,
    this.hasError = false,
    this.height = Sizes.button,
  });

  final Widget child;
  final bool hasError;

  /// Null = as tall as the content (text area).
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.field)),
        border: Border.all(color: hasError ? c.danger : c.fieldBorder),
      ),
      child: child,
    );
  }
}

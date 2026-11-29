import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';
import 'loading_dots.dart';

/// How an [AppButton] looks.
enum AppButtonVariant {
  /// Filled soot (light) / sage (dark): the screen's main action.
  primary,

  /// White with a border (« Modifier » next to « Publier »).
  outline,

  /// Filled red: confirms something that can't be undone.
  danger,

  /// White with a red border and red text (« Clôturer »).
  dangerOutline,
}

/// Main-action button: soot in light mode, sage in dark mode (see
/// [variant] for the others), 52 pt tall, rounded. Full width unless
/// [width] is given. An optional [icon] sits before the label (use `…Dir`
/// Lucide icons so arrows mirror in Arabic). Disabled when [onPressed] is
/// null.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.width,
    this.loading = false,
    this.variant = AppButtonVariant.primary,
    this.height = Sizes.button,
    this.textStyle,
    this.iconSize = _iconSize,
  });

  final AppButtonVariant variant;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// After the label (« Voir le profil complet › », C6); use a `…Dir` icon.
  final IconData? trailingIcon;
  final double? width;

  /// Shows the loading dots instead of the label (taps are ignored).
  final bool loading;

  /// Smaller buttons inside cards (B10 « Voir le contact », D3) set a
  /// lower [height] and a smaller [textStyle].
  final double height;
  final TextStyle? textStyle;
  final double iconSize;

  static const _iconGap = 10.0;
  static const _iconSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null;
    final (bg, ink, side) = switch (variant) {
      AppButtonVariant.primary => (c.primary, c.onPrimary, BorderSide.none),
      AppButtonVariant.outline => (
        c.surface,
        c.textPrimary,
        BorderSide(color: c.fieldBorder),
      ),
      AppButtonVariant.danger => (c.danger, c.background, BorderSide.none),
      AppButtonVariant.dangerOutline => (
        c.surface,
        c.danger,
        BorderSide(color: c.dangerLine),
      ),
    };
    final filled =
        variant == AppButtonVariant.primary ||
        variant == AppButtonVariant.danger;
    // A disabled filled button fades its fill; an outlined one its text.
    final fg = enabled || filled ? ink : ink.withValues(alpha: 0.4);
    return Semantics(
      button: true,
      enabled: enabled,
      child: SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: Material(
          color: enabled || !filled ? bg : bg.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.all(Radius.circular(Radii.button)),
            side: side,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: loading ? null : onPressed,
            child: loading
                ? Center(child: LoadingDots(colors: [fg, fg, fg]))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: iconSize, color: fg),
                        const SizedBox(width: _iconGap),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          style: (textStyle ?? context.type.button).copyWith(
                            color: fg,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (trailingIcon != null) ...[
                        const SizedBox(width: _iconGap),
                        Icon(trailingIcon, size: iconSize, color: fg),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// Colour of a [StateTile].
enum StateTone { green, blue, red, neutral }

/// The big soft tile of an empty / error / offline state, with a mist dot
/// on its top corner (F · Fil vide, Aucun résultat, Erreur…).
class StateTile extends StatelessWidget {
  const StateTile({super.key, required this.icon, this.tone = StateTone.green});

  final IconData icon;
  final StateTone tone;

  static const _size = 120.0;
  static const _radius = 33.0;
  static const _icon = 48.0;
  static const _dot = 20.0;
  static const _ring = 3.5;

  /// Centre of the dot, from the tile's top-end corner.
  static const _dotInset = Offset(5.75, 7.75);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fill, ink) = switch (tone) {
      StateTone.green => (c.greenSoft, c.textPrimary),
      StateTone.blue => (c.infoSoft, c.textPrimary),
      StateTone.red => (c.dangerSoft, c.danger),
      StateTone.neutral => (c.segmentTrack, c.textPrimary),
    };
    const outer = _dot + 2 * _ring;
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                borderRadius: const BorderRadius.all(Radius.circular(_radius)),
              ),
              child: Icon(icon, size: _icon, color: ink),
            ),
          ),
          PositionedDirectional(
            top: _dotInset.dy - outer / 2,
            end: _dotInset.dx - outer / 2,
            child: Container(
              width: outer,
              height: outer,
              decoration: BoxDecoration(
                color: c.blueTile,
                shape: BoxShape.circle,
                border: Border.all(color: c.background, width: _ring),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The success badge (F · Succès): a moss disc with a check in a soft ring.
/// [size] is the ring's diameter (D3 uses a smaller one).
class SuccessBadge extends StatelessWidget {
  const SuccessBadge({super.key, this.size = large});

  static const large = 131.5;
  static const small = 96.0;

  final double size;

  static const _inner = 84.0 / large;
  static const _icon = 40.0 / large;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.greenSoft, shape: BoxShape.circle),
      child: Container(
        width: size * _inner,
        height: size * _inner,
        decoration: BoxDecoration(color: c.brandAccent, shape: BoxShape.circle),
        child: Icon(LucideIcons.check, size: size * _icon, color: c.paper),
      ),
    );
  }
}

/// A centred state: [badge], title, text, then an optional main [action]
/// (an AppButton) and a [secondary] link. Used for empty lists, load
/// errors, « Bientôt » tabs and the success screen.
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.badge,
    required this.title,
    required this.text,
    this.action,
    this.secondary,
    this.textStyle,
    this.titleStyle,
  });

  final Widget badge;
  final String title;
  final String text;
  final Widget? action;
  final Widget? secondary;

  /// Defaults to `context.type.stateText`.
  final TextStyle? textStyle;

  /// Defaults to `context.type.cardTitle`.
  final TextStyle? titleStyle;

  static const _textWidth = 310.0;
  static const _badgeGap = 22.0;
  static const _actionInset = 12.0;
  static const _linkGap = 14.5;
  static const _actionGap = 21.5;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(height: _badgeGap),
        Text(
          title,
          style: titleStyle ?? type.cardTitle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _textWidth),
          child: Text(
            text,
            style: textStyle ?? type.stateText,
            textAlign: TextAlign.center,
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: _actionGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _actionInset),
            child: action,
          ),
        ],
        if (secondary != null) ...[
          const SizedBox(height: _linkGap),
          secondary!,
        ],
      ],
    );
  }
}

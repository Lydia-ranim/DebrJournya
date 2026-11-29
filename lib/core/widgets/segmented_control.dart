import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// One option of a [SegmentedControl]. A disabled one stays visible, greyed;
/// tapping it calls [SegmentedControl.onDisabledTap] (to explain why).
class Segment<T> {
  const Segment(this.value, this.label, {this.enabled = true});

  final T value;
  final String label;
  final bool enabled;
}

/// Two or three exclusive options on a plaster track (C3 « Job · Mission ·
/// Événement », « Payé · Non rémunéré »); the chosen one is a white pill.
class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.onDisabledTap,
  });

  final List<Segment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;
  final ValueChanged<T>? onDisabledTap;

  static const _height = 47.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 4, vertical: 3);
  static const _radius = 12.0;
  static const _pillRadius = 9.5;
  static const _disabledAlpha = 0.4;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Container(
      constraints: const BoxConstraints(minHeight: _height),
      padding: _padding,
      decoration: BoxDecoration(
        color: c.segmentTrack,
        borderRadius: const BorderRadius.all(Radius.circular(_radius)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final s in segments)
              Expanded(
                child: _SegmentButton(
                  label: s.label,
                  selected: s.value == value,
                  enabled: s.enabled,
                  style: s.value == value
                      ? type.segmentSelected
                      : type.segment.copyWith(
                          color: s.enabled
                              ? null
                              : c.textSecondary.withValues(
                                  alpha: _disabledAlpha,
                                ),
                        ),
                  radius: _pillRadius,
                  onTap: () {
                    if (!s.enabled) {
                      onDisabledTap?.call(s.value);
                    } else if (s.value != value) {
                      onChanged(s.value);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.style,
    required this.radius,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final TextStyle style;
  final double radius;
  final VoidCallback onTap;

  /// Small vertical padding: one line is centred by the track's minimum
  /// height; two lines (C6 « Meilleure correspondance ») stay compact.
  static const _textPadding = EdgeInsets.symmetric(horizontal: 6, vertical: 4);
  static const _shadowBlur = 4.0;
  static const _shadowOffset = Offset(0, 1);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final corners = BorderRadius.all(Radius.circular(radius));
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: DecoratedBox(
        decoration: selected
            ? BoxDecoration(
                color: c.surface,
                borderRadius: corners,
                boxShadow: [
                  BoxShadow(
                    color: c.shadow,
                    blurRadius: _shadowBlur,
                    offset: _shadowOffset,
                  ),
                ],
              )
            : const BoxDecoration(),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: corners,
            onTap: onTap,
            child: Container(
              alignment: Alignment.center,
              padding: _textPadding,
              // Only a label of several words may take two lines; one word
              // shrinks (large text) rather than break in its middle.
              child: label.contains(' ')
                  ? Text(
                      label,
                      style: style,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, style: style, maxLines: 1),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

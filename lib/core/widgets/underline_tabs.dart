import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// Text tabs over a thin track, the chosen one underlined (B4 « Pour toi /
/// Tout »).
class UnderlineTabs<T> extends StatelessWidget {
  const UnderlineTabs({
    super.key,
    required this.tabs,
    required this.value,
    required this.onChanged,
  });

  final List<(T, String)> tabs;
  final T value;
  final ValueChanged<T> onChanged;

  static const _tabPadding = EdgeInsetsDirectional.fromSTEB(2.5, 6, 2.5, 11);

  /// Between two tabs; the track runs under it, the bar does not.
  static const _gap = 23.5;
  static const _track = 1.5;
  static const _bar = 3.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    // The thin track is painted behind the tabs; the chosen tab's bar
    // covers it.
    return DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(
          bottom: BorderSide(color: c.line, width: _track),
        ),
      ),
      // Long counts with large text on a small phone: shrink, don't spill.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, (key, label)) in tabs.indexed) ...[
              if (i > 0) const SizedBox(width: _gap),
              Semantics(
                selected: key == value,
                button: true,
                child: InkWell(
                  onTap: () => onChanged(key),
                  child: Container(
                    padding: _tabPadding,
                    decoration: BoxDecoration(
                      border: BorderDirectional(
                        bottom: BorderSide(
                          color: key == value
                              ? c.textPrimary
                              : Colors.transparent,
                          width: _bar,
                        ),
                      ),
                    ),
                    child: Text(
                      label,
                      style: key == value ? type.tabSelected : type.tab,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

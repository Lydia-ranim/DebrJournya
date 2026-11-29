import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../text/direction.dart';
import '../theme/app_colors.dart';
import '../theme/tokens.dart';
import 'field_frame.dart';
import 'field_tap_area.dart';

/// Rounded search box with a magnifier, and a clear button once something
/// is typed (B4).
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.clearLabel,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;

  /// Tooltip of the clear button.
  final String clearLabel;
  final ValueChanged<String> onChanged;

  static const _height = 50.0;
  static const _icon = 20.0;
  static const _padding = EdgeInsetsDirectional.only(start: 16, end: 6);
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return FieldTapArea(
      child: FieldBox(
        height: _height,
        child: Padding(
          padding: _padding,
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => Row(
              children: [
                Icon(LucideIcons.search, size: _icon, color: c.textPrimary),
                const SizedBox(width: _gap),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onChanged,
                    textDirection: textDirectionOf(value.text),
                    textInputAction: TextInputAction.search,
                    style: type.search,
                    cursorColor: c.textPrimary,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: type.searchHint,
                    ),
                  ),
                ),
                if (value.text.isNotEmpty)
                  IconButton(
                    tooltip: clearLabel,
                    icon: Icon(
                      LucideIcons.x,
                      size: _icon,
                      color: c.textPrimary,
                    ),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  )
                else
                  const SizedBox(width: Space.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

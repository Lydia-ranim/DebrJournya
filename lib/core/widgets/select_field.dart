import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';
import 'field_frame.dart';

/// A form field whose value is picked from a list (« Université »,
/// « Ville »): the field box with the value (or a grey [hint]) and a
/// chevron. [onTap] opens the picker.
class SelectField extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.hint,
    this.error,
    this.helper,
    this.leadingIcon,
    this.chevron = true,
  });

  final String label;
  final String? value;
  final String? hint;
  final VoidCallback? onTap;
  final String? error;
  final String? helper;

  /// Icon before the value (C3 clock / calendar boxes).
  final IconData? leadingIcon;

  /// The trailing « ⌄ » (off for date and time boxes).
  final bool chevron;

  static const _padding = EdgeInsetsDirectional.only(start: 16, end: 14);
  static const _chevron = 20.0;
  static const _leading = 18.0;
  static const _leadingGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final empty = value == null || value!.isEmpty;
    return Semantics(
      button: true,
      label: label,
      value: empty ? hint : value,
      child: FieldFrame(
        label: label,
        error: error,
        helper: helper,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.all(Radius.circular(Radii.field)),
            child: FieldBox(
              hasError: error != null,
              child: Padding(
                padding: _padding,
                child: Row(
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon, size: _leading, color: c.textPrimary),
                      const SizedBox(width: _leadingGap),
                    ],
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          empty ? (hint ?? '') : value!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: empty
                              ? type.input.copyWith(
                                  color: c.textSecondary.withValues(
                                    alpha: 0.45,
                                  ),
                                  fontWeight: FontWeight.w500,
                                )
                              : type.input,
                        ),
                      ),
                    ),
                    if (chevron)
                      Icon(
                        LucideIcons.chevronDown,
                        size: _chevron,
                        color: c.textPrimary,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

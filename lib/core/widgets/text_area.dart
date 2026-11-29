import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../text/direction.dart';
import '../theme/app_colors.dart';
import '../theme/tokens.dart';
import 'field_frame.dart';

/// Multi-line field with a « 72 / 160 caractères » counter under it (B1
/// bio, C3 description, B9 message). Typing stops at [maxLength].
class TextArea extends StatelessWidget {
  const TextArea({
    super.key,
    required this.label,
    required this.controller,
    required this.maxLength,
    this.hint,
    this.error,
    this.minLines = 3,
    this.onChanged,
    this.showCount = true,
  });

  /// The « 12/160 » counter under the box (B9's message has none).
  final bool showCount;

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final String? hint;
  final String? error;
  final int minLines;
  final ValueChanged<String>? onChanged;

  static const _padding = EdgeInsetsDirectional.symmetric(
    horizontal: 15,
    vertical: 14,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final style = context.type.body.copyWith(color: c.textPrimary, height: 1.5);
    return Semantics(
      label: label,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => FieldFrame(
          label: label,
          error: error,
          helper: showCount
              ? l.commonCharCount(value.text.characters.length, maxLength)
              : null,
          child: FieldBox(
            height: null,
            hasError: error != null,
            child: Padding(
              padding: _padding,
              child: TextField(
                controller: controller,
                textDirection: textDirectionOf(value.text),
                minLines: minLines,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                style: style,
                cursorColor: c.textPrimary,
                onChanged: onChanged,
                inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: style.copyWith(
                    color: c.textSecondary.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

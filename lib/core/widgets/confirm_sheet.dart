import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'text_action.dart';

/// Asks before an action that can't be undone (C5 « Clôturer », D2
/// « Supprimer mon compte »). Resolves to true only when [confirmLabel] is
/// tapped; [danger] paints that button red.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String text,
  required String confirmLabel,
  required String cancelLabel,
  bool danger = false,
}) async {
  final c = context.colors;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    backgroundColor: c.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (context) => _ConfirmSheet(
      title: title,
      text: text,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      danger: danger,
    ),
  );
  return ok ?? false;
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.title,
    required this.text,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.danger,
  });

  final String title;
  final String text;
  final String confirmLabel;
  final String cancelLabel;
  final bool danger;

  static const _padding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    Space.xxl,
    Space.page,
    Space.lg,
  );

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return SingleChildScrollView(
      padding: _padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: type.cardTitle),
          const SizedBox(height: Space.sm),
          Text(text, style: type.formLead),
          const SizedBox(height: Space.xxl),
          AppButton(
            label: confirmLabel,
            variant: danger
                ? AppButtonVariant.danger
                : AppButtonVariant.primary,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: Space.sm),
          Center(
            child: TextAction(
              label: cancelLabel,
              onTap: () => Navigator.of(context).pop(false),
            ),
          ),
        ],
      ),
    );
  }
}

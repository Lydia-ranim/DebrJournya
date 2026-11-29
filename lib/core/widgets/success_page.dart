import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'app_button.dart';
import 'state_view.dart';
import 'text_action.dart';

/// F « Succès »: the green badge, a title, a short text, the main button
/// and a link, a little above the middle (C3 published, B9 sent).
class SuccessPage extends StatelessWidget {
  const SuccessPage({
    super.key,
    required this.title,
    required this.text,
    required this.actionLabel,
    required this.onAction,
    required this.linkLabel,
    required this.onLink,
  });

  final String title;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;
  final String linkLabel;
  final VoidCallback onLink;

  static const _raise = 40.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            // Sits a little above the middle, as in the mockups.
            padding: const EdgeInsetsDirectional.fromSTEB(
              Space.page,
              Space.page,
              Space.page,
              _raise,
            ),
            child: StateView(
              badge: const SuccessBadge(),
              title: title,
              titleStyle: context.type.successTitle,
              text: text,
              textStyle: context.type.successText,
              action: AppButton(label: actionLabel, onPressed: onAction),
              secondary: TextAction(
                label: linkLabel,
                onTap: onLink,
                style: context.type.actionLarge,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:debrjournya/core/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final lang in ['fr', 'ar']) {
    testWidgets('a trailing icon sits after the label ($lang)', (tester) async {
      await tester.pumpWidget(
        harness(
          Scaffold(
            body: AppButton(
              label: 'Voir le profil complet',
              icon: LucideIcons.user,
              trailingIcon: LucideIcons.chevronRightDir,
              variant: AppButtonVariant.outline,
              onPressed: () {},
            ),
          ),
          locale: Locale(lang),
        ),
      );
      final label = tester.getRect(find.text('Voir le profil complet'));
      final trailing = tester.getRect(find.byIcon(LucideIcons.chevronRightDir));
      final leading = tester.getRect(find.byIcon(LucideIcons.user));
      if (lang == 'fr') {
        expect(trailing.left, greaterThan(label.right));
        expect(leading.right, lessThan(label.left));
      } else {
        expect(trailing.right, lessThan(label.left));
        expect(leading.left, greaterThan(label.right));
      }
    });
  }
}

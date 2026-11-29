import 'package:debrjournya/core/widgets/step_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final (lang, startsAt) in [('fr', 20.0), ('ar', 370.0 - 350 / 3)]) {
    testWidgets('the bar spans the page and fills from the start ($lang)', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 200);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        harness(
          const Scaffold(body: StepProgress(step: 1, total: 3)),
          locale: Locale(lang),
        ),
      );
      final track = tester.getRect(
        find.descendant(
          of: find.byType(StepProgress),
          matching: find.byType(Stack),
        ),
      );
      expect(track.left, 20);
      expect(track.width, 350);
      final fill = tester.getRect(find.byType(FractionallySizedBox));
      expect(fill.left, moreOrLessEquals(startsAt));
      expect(fill.width, moreOrLessEquals(350 / 3));
    });
  }
}

import 'package:debrjournya/core/widgets/underline_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('long labels on a narrow phone shrink instead of overflowing', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      harness(
        MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.3,
          maxScaleFactor: 1.3,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: UnderlineTabs<bool>(
                tabs: const [
                  (false, 'Actives (128)'),
                  (true, 'Passées (1024)'),
                ],
                value: false,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Passées (1024)'), findsOneWidget);
  });
}

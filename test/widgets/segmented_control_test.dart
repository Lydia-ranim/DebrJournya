import 'package:debrjournya/core/widgets/segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('large text: a one-word label shrinks, it is never cut in two', (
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
              child: SegmentedControl<int>(
                segments: const [
                  Segment(0, 'Jobs'),
                  Segment(1, 'Missions'),
                  Segment(2, 'Événements'),
                ],
                value: 1,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final text = tester.renderObject<RenderParagraph>(find.text('Événements'));
    final boxes = text.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 10),
    );
    expect(boxes.map((b) => b.top).toSet(), hasLength(1));
  });
}

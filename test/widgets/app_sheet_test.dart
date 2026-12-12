import 'package:debrjournya/core/widgets/app_sheet.dart';
import 'package:debrjournya/core/widgets/confirm_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Seen on a Galaxy A15 (Android 16, 3-button navigation): the last button
/// of a sheet sat under the system navigation bar, because `useSafeArea`
/// keeps a sheet away from the top and the sides only.
void main() {
  const navBar = 48.0;
  const screen = Size(390, 844);

  Future<void> open(
    WidgetTester tester,
    void Function(BuildContext) show,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = screen;
    tester.view.padding = const FakeViewPadding(bottom: navBar);
    tester.view.viewPadding = const FakeViewPadding(bottom: navBar);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      harness(
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => show(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a confirm sheet keeps « Annuler » above the navigation bar', (
    tester,
  ) async {
    await open(
      tester,
      (context) => showConfirmSheet(
        context,
        title: 'Clôturer ?',
        text: 'Texte',
        confirmLabel: 'Clôturer',
        cancelLabel: 'Annuler',
      ),
    );
    final cancel = tester.getRect(find.text('Annuler'));
    expect(cancel.bottom, lessThanOrEqualTo(screen.height - navBar));
  });

  testWidgets('any app sheet keeps its content above the navigation bar', (
    tester,
  ) async {
    await open(
      tester,
      (context) => showAppSheet<void>(
        context,
        builder: (_) => const SizedBox(height: 120, child: Text('fin')),
      ),
    );
    final end = tester.getRect(find.text('fin'));
    expect(end.bottom, lessThanOrEqualTo(screen.height - navBar));
  });

  testWidgets('with the keyboard open, the content sits on the keyboard', (
    tester,
  ) async {
    const keyboard = 300.0;
    await open(
      tester,
      (context) =>
          showAppSheet<void>(context, builder: (_) => const TextField()),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byType(TextField));
    expect(field.bottom, lessThanOrEqualTo(screen.height - keyboard));
    // …and not nav bar + keyboard: the keyboard already covers the bar.
    expect(field.bottom, greaterThan(screen.height - keyboard - navBar));
  });
}

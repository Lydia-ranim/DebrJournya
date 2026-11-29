import 'package:debrjournya/core/widgets/app_text_field.dart';
import 'package:debrjournya/core/widgets/field_frame.dart';
import 'package:debrjournya/core/widgets/search_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// The whole box opens the keyboard, not only its line of text.
void main() {
  setUpAll(loadAppFonts);
  setUp(resetPrefs);

  for (final (name, build) in <(String, Widget Function())>[
    (
      'AppTextField',
      () => AppTextField(label: 'Nom', controller: TextEditingController()),
    ),
    (
      'AppTextField with a prefix',
      () => AppTextField(
        label: 'Numéro',
        prefix: '+213',
        controller: TextEditingController(),
      ),
    ),
    (
      'SearchField',
      () => SearchField(
        controller: TextEditingController(),
        hint: 'Rechercher',
        clearLabel: 'Effacer',
        onChanged: (_) {},
      ),
    ),
  ]) {
    for (final top in [true, false]) {
      testWidgets('$name: ${top ? 'top' : 'bottom'} edge', (tester) async {
        await tester.pumpWidget(
          harness(Scaffold(body: Center(child: build()))),
        );
        final box = tester.getRect(find.byType(FieldBox));
        await tester.tapAt(
          Offset(box.left + 30, top ? box.top + 5 : box.bottom - 5),
        );
        await tester.pump();
        expect(tester.testTextInput.isVisible, isTrue);
      });
    }
  }
}

import 'package:debrjournya/core/text/direction.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('free text follows its first strong character', () {
    expect(
      textDirectionOf('Étudiante en M1. Dispo le week-end.'),
      TextDirection.ltr,
    );
    expect(textDirectionOf('طالبة في الماستر. متاحة.'), TextDirection.rtl);
    expect(textDirectionOf('2 ans de service, café'), TextDirection.ltr);
    expect(textDirectionOf('  « مرحبا » Salut'), TextDirection.rtl);
  });

  test('no letters → no opinion (the screen direction applies)', () {
    expect(textDirectionOf(''), isNull);
    expect(textDirectionOf('12 – 14 !'), isNull);
  });

  test('isolate keeps a name in one piece inside the other language', () {
    // FSI … PDI: the name's trailing dot stays with the name in Arabic.
    expect(isolate('Yasmine B.'), '\u2068Yasmine B.\u2069');
    expect(isolate(''), '');
  });

  testWidgets('startAlign hugs the screen’s start side', (tester) async {
    late TextAlign rtl, ltr;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Builder(
          builder: (context) {
            rtl = startAlign(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            ltr = startAlign(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect((rtl, ltr), (TextAlign.right, TextAlign.left));
  });
}

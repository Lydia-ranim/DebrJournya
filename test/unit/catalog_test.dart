import 'package:debrjournya/core/catalog/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keys are unique in every list', () {
    for (final list in [
      Catalog.skills,
      Catalog.studyYears,
      Catalog.languages,
      Catalog.activities,
      Catalog.fields,
      Catalog.universities,
    ]) {
      final keys = list.map((e) => e.key).toList();
      expect(keys.toSet().length, keys.length);
    }
  });

  test('labels in both languages, custom values shown as typed', () {
    expect(Catalog.skill('cashier', 'fr'), 'Caisse');
    expect(Catalog.skill('cashier', 'ar'), 'الصندوق');
    expect(Catalog.skill(Catalog.custom(' Photoshop '), 'ar'), 'Photoshop');
    expect(Catalog.isCustom('~x'), isTrue);
  });

  test('search ignores accents and case, in French and Arabic', () {
    expect(Catalog.search(Catalog.universities, 'batna').length, 2);
    expect(Catalog.search(Catalog.universities, 'BEJAIA').single.key, 'bejaia');
    expect(Catalog.search(Catalog.fields, 'génie').length, 2);
    expect(Catalog.search(Catalog.skills, 'الصندوق').single.key, 'cashier');
    expect(Catalog.search(Catalog.skills, '').length, Catalog.skills.length);
  });
}

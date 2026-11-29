import 'package:debrjournya/core/theme/app_colors.dart';
import 'package:debrjournya/features/applications/widgets/application_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('universityShort', () {
    test('drops « Université » from catalogue names', () {
      expect(universityShort('batna2', 'fr'), 'Batna 2');
      expect(universityShort('alger1', 'fr'), 'Alger 1');
      expect(universityShort('tizi', 'fr'), 'Tizi Ouzou');
      expect(universityShort('batna2', 'ar'), 'باتنة 2');
    });

    test('keeps names without the prefix and typed ones', () {
      expect(universityShort('usthb', 'fr'), 'USTHB (Bab Ezzouar)');
      expect(
        universityShort('~Université des sciences islamiques', 'fr'),
        'Université des sciences islamiques',
      );
      expect(universityShort('', 'fr'), '');
    });
  });

  test('avatarColor: the same person always gets the same colour', () {
    const c = AppColors.light;
    final palette = [c.greenSoft, c.blueTile, c.sandTile];
    final ids = ['seed-sara', 'seed-amine', 'seed-long', 'u1', 'u2', 'u3'];
    final colours = {for (final id in ids) avatarColor(c, id)};
    expect(palette.toSet().containsAll(colours), isTrue);
    expect(colours.length, greaterThan(1), reason: 'not all alike');
    expect(avatarColor(c, 'seed-sara'), avatarColor(c, 'seed-sara'));
  });
}

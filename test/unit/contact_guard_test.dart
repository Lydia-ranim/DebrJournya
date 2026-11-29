import 'package:debrjournya/core/text/contact_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('phone numbers, e-mails, links and handles are caught', () {
    for (final s in [
      '0661 23 45 67',
      'appelle 0661234567',
      '+213661234567',
      '+213 6 61 23 45 67',
      '00213661234567',
      '06.61.23.45.67',
      '06-61-23-45-67',
      '021 23 45 67',
      '213661234567',
      '٠٦٦١٢٣٤٥٦٧',
      'amina@mail.com',
      'www.site.dz',
      'https://x.co/abc',
      'mon site : cafe-ezzahra.dz',
      'insta : @amina_b',
      // Numbers dressed up to get past a naive check.
      '0661/23/45/67',
      '0661,23,45,67',
      '0661_23_45_67',
      '(0661) 23 45 67',
      '0661·23·45·67',
      '0661–23–45–67',
      '0661 - 23 - 45 - 67',
      '0 6 6 1 2 3 4 5 6 7',
      'n° 661 23 45 67',
      '661.23.45.67',
      '6 6 1 2 3 4 5 6 7',
      'tél0661 23 45 67',
      '0661\u00a023\u00a045\u00a067',
      '0661\u200b23\u200b45\u200b67',
      '(+213) 661-23-45-67',
      '０６６１２３４５６７',
      '٠٦٦١/٢٣/٤٥/٦٧',
    ]) {
      expect(ContactGuard.hasContact(s), isTrue, reason: s);
    }
  });

  test('ordinary text passes', () {
    for (final s in [
      'Master 1, 2 ans d’expérience',
      '8h-14h, Sam. & dim.',
      '1 500 DA par service',
      '1 500 000 DA',
      'Année 2025-2026',
      'Ouvert 7j/7',
      'Disponible le 12/11',
      'Bac 2024 mention bien',
      'M. Rachid, Café Ezzahra',
      'طالبة في السنة الأولى ماستر',
      'Le 05/12/2026 de 08:00 à 14:00',
      'Le 06/12/2026 08:00 - 17:00',
      'Du 05.12.2026 au 07.12.2026',
      'Le 05/12/2026, 12 places',
      'Le 05/12/2026 - 12 places',
      'Du 5-12-2026 au 17-12-2026 09:00',
      'De 07:00-15:00 ou 06:00-14:00',
      'De 07h00-15h00 ou 06h00-14h00',
      '500 / 600 / 700 DA',
      '5 000 - 6 000 DA',
      'Les 05, 06, 07, 08 et 09 décembre',
      'Les 05, 06, 07, 08, 09 décembre',
      '',
    ]) {
      expect(ContactGuard.hasContact(s), isFalse, reason: s);
    }
  });
}

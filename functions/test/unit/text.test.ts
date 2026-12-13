// Parity with lib/core/text (contact_guard_test.dart, fold): former rules.sql
// cases 3–8, 120, 121, 48 and the C8 short name (153).
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { fold, hasContactInfo, shortName } from '../../src/lib/text';

test('120 contact details detected', () => {
  for (const t of [
    '0661 23 45 67', '+213661234567', '06.61.23.45.67', 'amina@mail.com', 'www.site.dz',
    'insta: @amina', '021 23 45 67', '0661/23/45/67', '0661,23,45,67', '0661_23_45_67',
    '(0661) 23 45 67', '0661·23·45·67', '0 6 6 1 2 3 4 5 6 7', 'n° 661 23 45 67',
    '0661​23​45​67', '(+213) 661-23-45-67', '０６６１２３４５６７',
    'Appelle-moi au 0661 23 45 67', 'Écris à amina@mail.com', 'Mon site www.amina.dz',
    'insta: @amina_dz', 'رقمي ٠٦٦١٢٣٤٥٦٧', 'Appelez le 0661 98 76 54 pour postuler.',
    'Mon numéro : 0661234567', 'voir monsite.com',
  ]) {
    assert.equal(hasContactInfo(t), true, t);
  }
});

test('121 ordinary text passes', () => {
  for (const t of [
    "Master 1, 2 ans d'expérience", '8h-14h', '1 500 DA', 'Ouvert 7j/7 de 8h à 22h', 'Bac+3 en 2024',
    'Le 05/12/2026 - 12 places', 'De 07:00-15:00 ou 06:00-14:00', '500 / 600 / 700 DA',
    'Les 05, 06, 07, 08, 09 décembre', "Master 1, 2 ans d'expérience, dispo 8h-14h, 1 500 DA", '',
  ]) {
    assert.equal(hasContactInfo(t), false, t);
  }
});

test('48 search folding: accents, case, Arabic variants, hyphens', () => {
  assert.equal(fold('CAFÉ'), 'cafe');
  assert.equal(fold('  Bab-Ezzouar  '), 'bab ezzouar');
  assert.equal(fold('أحمد إسلام آمنة'), 'احمد اسلام امنه');
  assert.equal(fold('Œuvre'), 'ouvre');
});

test('153 short name: first name + last initial', () => {
  assert.equal(shortName('Karim Test'), 'Karim T.');
  assert.equal(shortName('  lina ben ali '), 'lina A.');
  assert.equal(shortName('Sofia'), 'Sofia');
});

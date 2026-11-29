import 'dart:io';

import 'package:debrjournya/core/geo/geo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final geo = Geo.parse(File('assets/data/communes.json').readAsStringSync());

  test(
    'all 58 wilayas, each with its communes and one « Autre commune » last',
    () {
      expect(geo.wilayas, hasLength(58));
      for (final w in geo.wilayas) {
        final list = geo.communesOf(w.code);
        expect(list.where((c) => c.isOther), hasLength(1), reason: w.fr);
        expect(list.last.isOther, isTrue);
        expect(list.last.id, Geo.otherBase + w.code);
      }
      expect(geo.communesOf(16).where((c) => !c.isOther), hasLength(57));
    },
  );

  test('distance between commune centres', () {
    final centre = geo.commune(556)!; // Alger-Centre
    final babEzzouar = geo.commune(558)!;
    expect(centre.fr, 'Alger-Centre');
    expect(Geo.km(centre, babEzzouar), closeTo(12.8, 0.5));
    expect(Geo.km(centre, centre), 0);
  });

  test('search ignores accents and case, in French and Arabic', () {
    expect(geo.search('setif').map((c) => c.fr), contains('Sétif'));
    expect(geo.search('سطيف').map((c) => c.fr), contains('Sétif'));
    expect(geo.search('bab ez').first.fr, 'Bab Ezzouar');
    expect(geo.search(''), isEmpty);
  });

  test('place labels', () {
    expect(geo.place(558, 'fr'), 'Bab Ezzouar');
    expect(geo.place(558, 'ar'), 'باب الزوار');
    expect(geo.place(Geo.otherBase + 16, 'fr'), 'Alger');
    expect(geo.placeWithWilaya(558, 'fr'), 'Bab Ezzouar · Alger');
    expect(
      geo.placeWithWilaya(Geo.otherBase + 5, 'fr'),
      'Autre commune · Batna',
    );
    expect(geo.place(-1, 'fr'), '');
  });
}

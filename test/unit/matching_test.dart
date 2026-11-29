import 'package:debrjournya/core/matching/match.dart';
import 'package:debrjournya/core/matching/schedule.dart';
import 'package:debrjournya/core/matching/week_grid.dart';
import 'package:flutter_test/flutter_test.dart';

// Days: 0 = Monday … 6 = Sunday. Times in minutes since midnight.
const mon = 0, thu = 3, fri = 4, sat = 5, sun = 6;
int dayBits(List<int> days) => days.fold(0, (b, d) => b | (1 << d));
int cells(List<(int, DaySlot)> list) =>
    list.fold(0, (b, c) => b | (1 << WeekGrid.cell(c.$1, c.$2)));
WeekGrid grid(List<(int, DaySlot)> list) => WeekGrid(cells(list));

void main() {
  group('WeekGrid', () {
    test('moments fill every day, and come back from the grid', () {
      final g = WeekGrid.fromMoments({DaySlot.morning, DaySlot.evening});
      for (var d = 0; d < 7; d++) {
        expect(g.has(d, DaySlot.morning), isTrue);
        expect(g.has(d, DaySlot.afternoon), isFalse);
      }
      expect(g.moments, {DaySlot.morning, DaySlot.evening});
      final one = const WeekGrid().toggle(sat, DaySlot.night);
      expect(one.moments, {DaySlot.night});
      expect(one.toggle(sat, DaySlot.night).isEmpty, isTrue);
      expect(g.withSlot(DaySlot.morning, false).moments, {DaySlot.evening});
    });
  });

  group('availability fit', () {
    const weekend8to14 = Schedule.recurring(
      days: 96, // Saturday + Sunday
      start: 480,
      end: 840,
    );

    test('weekend 8h–14h with both mornings free', () {
      final g = grid([(sat, DaySlot.morning), (sun, DaySlot.morning)]);
      expect(availabilityFit(weekend8to14, g), closeTo(480 / 720, 1e-9));
      expect(
        matchingCells(weekend8to14, g),
        cells([(sat, DaySlot.morning), (sun, DaySlot.morning)]),
      );
    });

    test('adding the Saturday afternoon covers more hours', () {
      final g = grid([
        (sat, DaySlot.morning),
        (sat, DaySlot.afternoon),
        (sun, DaySlot.morning),
      ]);
      expect(availabilityFit(weekend8to14, g), closeTo(600 / 720, 1e-9));
    });

    test('overnight shift 22h–6h sits in that day’s night slot', () {
      final s = Schedule.recurring(days: dayBits([fri]), start: 1320, end: 360);
      expect(availabilityFit(s, grid([(fri, DaySlot.night)])), 1.0);
      expect(availabilityFit(s, grid([(sat, DaySlot.night)])), 0.0);
      expect(
        matchingCells(s, grid([(fri, DaySlot.night)])),
        cells([(fri, DaySlot.night)]),
      );
    });

    test('a shift after midnight counts in the next morning', () {
      final s = Schedule.recurring(days: dayBits([fri]), start: 1380, end: 540);
      // 23h–9h: 7 h of Friday night, 1 h of Saturday morning.
      expect(
        availabilityFit(s, grid([(sat, DaySlot.morning)])),
        closeTo(60 / 600, 1e-9),
      );
    });

    test('early hours belong to the previous night', () {
      final s = Schedule.recurring(days: dayBits([mon]), start: 300, end: 540);
      expect(availabilityFit(s, grid([(mon, DaySlot.morning)])), 0.25);
      expect(availabilityFit(s, grid([(sun, DaySlot.night)])), 0.25);
      expect(
        availabilityFit(
          s,
          grid([(mon, DaySlot.morning), (sun, DaySlot.night)]),
        ),
        0.5,
      );
      expect(
        matchingCells(s, grid([(sun, DaySlot.night)])),
        cells([(sun, DaySlot.night)]),
      );
    });

    test('a single-date range counts each of its weekdays', () {
      final s = Schedule.once(
        date: DateTime(2026, 11, 12), // Thursday
        until: DateTime(2026, 11, 14), // Saturday
        start: 540,
        end: 1020,
      );
      expect(s.weekdays, dayBits([thu, fri, sat]));
      final afternoons = const WeekGrid().withSlot(DaySlot.afternoon, true);
      expect(availabilityFit(s, afternoons), closeTo(900 / 1440, 1e-9));
    });

    test('a range of a week or more covers every day', () {
      final s = Schedule.once(
        date: DateTime(2026, 12, 1),
        until: DateTime(2026, 12, 20),
        start: 480,
        end: 720,
      );
      expect(s.weekdays, 127);
    });

    test('nothing free → 0', () {
      expect(availabilityFit(weekend8to14, const WeekGrid()), 0.0);
    });

    test('past single dates', () {
      final s = Schedule.once(
        date: DateTime(2026, 11, 12),
        start: 480,
        end: 600,
      );
      expect(s.isPast(DateTime(2026, 11, 12, 23)), isFalse);
      expect(s.isPast(DateTime(2026, 11, 13)), isTrue);
      expect(weekend8to14.isPast(DateTime(2030)), isFalse);
    });
  });

  group('score', () {
    test('skills: share of required skills owned', () {
      expect(skillsFit(const [], const ['service']), 1.0);
      expect(skillsFit(const ['service', 'cashier'], const ['service']), 0.5);
      expect(skillsFit(const ['~Photo'], const ['~photo']), 1.0);
      expect(skillsFit(const ['barista'], const []), 0.0);
    });

    test('distance: 1 at 0 km, 0 from 15 km', () {
      expect(distanceFit(0), 1.0);
      expect(distanceFit(7.5), 0.5);
      expect(distanceFit(15), 0.0);
      expect(distanceFit(40), 0.0);
    });

    test('0.5 availability + 0.3 skills + 0.2 distance, rounded', () {
      expect(
        matchScore(availability: 480 / 720, skills: 0.5, distance: 0.5),
        58,
      );
      expect(matchScore(availability: 1, skills: 1, distance: 1), 100);
      expect(matchScore(availability: 0, skills: 0, distance: 0), 0);
    });
  });
}

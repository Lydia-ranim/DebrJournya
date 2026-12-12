import 'dart:math' as math;

import 'schedule.dart';
import 'week_grid.dart';

/// Share of the post's hours that fall inside the student's free slots,
/// over the weekdays it happens on. Mirrors `private.availability_fit` in
/// the database (keep both in sync; vectors in test/unit/matching_test.dart).
double availabilityFit(Schedule s, WeekGrid g) => _overlap(s, g).$1;

/// Grid cells (`WeekGrid.cell` bits) of the student that the post uses.
int matchingCells(Schedule s, WeekGrid g) => _overlap(s, g).$2;

(double, int) _overlap(Schedule s, WeekGrid g) {
  final start = s.start;
  final end = s.end > s.start ? s.end : s.end + 1440;
  var total = 0, free = 0, cells = 0;
  for (var d = 0; d < 7; d++) {
    if (s.weekdays & (1 << d) == 0) continue;
    total += end - start;
    for (var o = -1; o <= 1; o++) {
      final day = (d + o) % 7;
      for (final slot in DaySlot.values) {
        final a = o * 1440 + slot.start, b = o * 1440 + slot.end;
        final overlap = math.min<int>(end, b) - math.max<int>(start, a);
        if (overlap > 0 && g.has(day, slot)) {
          free += overlap;
          cells |= 1 << WeekGrid.cell(day, slot);
        }
      }
    }
  }
  return (total == 0 ? 0.0 : free / total, cells);
}

/// Share of the required skills the student has (1 when none required).
/// Custom skills (`~text`) compare without case.
double skillsFit(List<String> required, List<String> owned) {
  if (required.isEmpty) return 1.0;
  final mine = owned.map((s) => s.toLowerCase()).toSet();
  final hits = required.where((s) => mine.contains(s.toLowerCase())).length;
  return hits / required.length;
}

/// « Pour toi » only suggests posts this close to the student's commune (a
/// student in Annaba gets no Batna suggestions); « Tout » shows every post.
/// Same value in SQL (`public.feed`).
const feedMaxKm = 30.0;

/// 1 at 0 km, falling linearly to 0 at 15 km.
double distanceFit(double km) => math.max(0, 1 - km / 15).toDouble();

/// `0.5 × availability + 0.3 × skills + 0.2 × distance`, as a percentage.
int matchScore({
  required double availability,
  required double skills,
  required double distance,
}) => (100 * (0.5 * availability + 0.3 * skills + 0.2 * distance)).round();

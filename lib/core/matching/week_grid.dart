import 'package:flutter/foundation.dart';

/// The four daily slots of the availability grid (spec F3).
enum DaySlot {
  morning(480, 720), // 8h–12h
  afternoon(720, 1020), // 12h–17h
  evening(1020, 1320), // 17h–22h
  night(1320, 1800); // 22h–6h (next morning)

  const DaySlot(this.start, this.end);

  /// Minutes since the day's midnight.
  final int start;
  final int end;
}

/// A student's weekly availability: 7 days × 4 slots, stored as 28 bits
/// (`bit = day * 4 + slot`, day 0 = Monday). Same layout in the database.
@immutable
class WeekGrid {
  const WeekGrid([this.bits = 0]);

  /// Every slot of the days in [moments] (B3's « moments préférés »).
  factory WeekGrid.fromMoments(Set<DaySlot> moments) {
    var g = const WeekGrid();
    for (final s in moments) {
      g = g.withSlot(s, true);
    }
    return g;
  }

  static const days = 7;
  static const all = (1 << 28) - 1;

  final int bits;

  static int cell(int day, DaySlot slot) => day * 4 + slot.index;

  bool has(int day, DaySlot slot) => bits & (1 << cell(day, slot)) != 0;

  bool get isEmpty => bits == 0;

  WeekGrid toggle(int day, DaySlot slot) =>
      WeekGrid(bits ^ (1 << cell(day, slot)));

  /// Turns [slot] on or off on every day.
  WeekGrid withSlot(DaySlot slot, bool on) {
    var b = bits;
    for (var d = 0; d < days; d++) {
      final m = 1 << cell(d, slot);
      b = on ? b | m : b & ~m;
    }
    return WeekGrid(b);
  }

  /// Slots that are on for at least one day.
  Set<DaySlot> get moments => {
    for (final s in DaySlot.values)
      if (Iterable.generate(days).any((d) => has(d, s))) s,
  };

  @override
  bool operator ==(Object other) => other is WeekGrid && other.bits == bits;

  @override
  int get hashCode => bits.hashCode;
}

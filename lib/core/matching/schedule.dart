import 'package:flutter/foundation.dart';

enum ScheduleKind { once, recurring }

/// When a post happens: one date (or a short range of dates) or every week
/// on some days, from [start] to [end] (minutes since midnight; an [end]
/// before [start] runs past midnight).
@immutable
class Schedule {
  const Schedule.once({
    required DateTime date,
    DateTime? until,
    required this.start,
    required this.end,
  }) : kind = ScheduleKind.once,
       dateStart = date,
       dateEnd = until,
       days = 0;

  const Schedule.recurring({
    required this.days,
    required this.start,
    required this.end,
  }) : kind = ScheduleKind.recurring,
       dateStart = null,
       dateEnd = null;

  final ScheduleKind kind;
  final DateTime? dateStart;
  final DateTime? dateEnd;

  /// Recurring days, bit 0 = Monday … bit 6 = Sunday.
  final int days;
  final int start;
  final int end;

  /// Weekdays the post happens on (bit 0 = Monday).
  int get weekdays {
    if (kind == ScheduleKind.recurring) return days;
    final first = _day(dateStart!);
    final last = _day(dateEnd ?? dateStart!);
    final count = last.difference(first).inDays + 1;
    if (count >= 7) return 127;
    var bits = 0;
    for (var i = 0; i < count; i++) {
      bits |= 1 << (first.add(Duration(days: i)).weekday - 1);
    }
    return bits;
  }

  /// Length of one occurrence in minutes.
  int get minutes => end > start ? end - start : end + 1440 - start;

  /// A single date (or range) that is over. Recurring posts never are.
  bool isPast(DateTime now) =>
      kind == ScheduleKind.once &&
      _day(dateEnd ?? dateStart!).isBefore(_day(now));

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Same days and hours (dates compared by day).
  @override
  bool operator ==(Object other) =>
      other is Schedule &&
      other.kind == kind &&
      other.days == days &&
      other.start == start &&
      other.end == end &&
      _sameDay(other.dateStart, dateStart) &&
      _sameDay(other.dateEnd, dateEnd);

  @override
  int get hashCode => Object.hash(
    kind,
    days,
    start,
    end,
    dateStart == null ? null : _day(dateStart!),
    dateEnd == null ? null : _day(dateEnd!),
  );

  static bool _sameDay(DateTime? a, DateTime? b) =>
      a == null || b == null ? a == b : _day(a) == _day(b);
}

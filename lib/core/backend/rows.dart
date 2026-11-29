import '../matching/schedule.dart';

/// Helpers to read and write database rows (also used for the offline cache).
abstract final class Rows {
  /// "HH:MM[:SS]" → minutes since midnight.
  static int minutes(Object? time) {
    final parts = (time as String).split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  /// Minutes since midnight → "HH:MM".
  static String time(int minutes) {
    final m = minutes % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:'
        '${(m % 60).toString().padLeft(2, '0')}';
  }

  static DateTime? date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  static String day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static List<String> strings(Object? value) => [
    for (final v in (value as List?) ?? const []) v as String,
  ];

  static Schedule schedule(Map<String, dynamic> r) => r['schedule'] == 'once'
      ? Schedule.once(
          date: date(r['date_start'])!,
          until: date(r['date_end']),
          start: minutes(r['start_time']),
          end: minutes(r['end_time']),
        )
      : Schedule.recurring(
          days: r['days'] as int,
          start: minutes(r['start_time']),
          end: minutes(r['end_time']),
        );

  static Map<String, dynamic> scheduleRow(Schedule s) => {
    'schedule': s.kind.name,
    'date_start': s.dateStart == null ? null : day(s.dateStart!),
    'date_end': s.dateEnd == null ? null : day(s.dateEnd!),
    'days': s.days,
    'start_time': time(s.start),
    'end_time': time(s.end),
  };
}

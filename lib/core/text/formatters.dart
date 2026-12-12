import '../l10n/app_localizations.dart';
import '../matching/schedule.dart';
import '../matching/week_grid.dart';

/// Amounts, schedules, dates, phone numbers and distances in the app's
/// language. Western digits in both languages (CLAUDE.md §6).
abstract final class Fmt {
  static const _nbsp = ' ';
  static const _dayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  /// Weekdays in display order, Saturday first (day 0 = Monday).
  static const weekOrder = [5, 6, 0, 1, 2, 3, 4];

  /// Short weekday name for chips and the availability grid.
  static String dayChip(AppLocalizations l, int day) =>
      l.fmtDayChip(_dayKeys[day]);

  /// `Sam.` (B9 « Dispos correspondantes »).
  static String dayShort(AppLocalizations l, int day) =>
      upperFirst(l.fmtDayShort(_dayKeys[day]));

  /// The student's free moments a post uses, as a sentence: « Samedi matin
  /// et dimanche matin sont libres dans ton calendrier. » [cells] are grid
  /// cells (`bit = day * 4 + slot`); more than three are grouped by moment
  /// (« sam. & dim. soir »).
  static String freeSlots(AppLocalizations l, int cells) {
    final parts = _slotParts(l, cells);
    if (parts.isEmpty) return '';
    return l.fmtFreeSlots(upperFirst(_and(l, parts)), _bitCount(cells));
  }

  /// The same moments without the sentence, for another person's slots
  /// (C8): « sam. & dim. matin ».
  static String freeMoments(AppLocalizations l, int cells) {
    final parts = _slotParts(l, cells);
    return parts.isEmpty ? '' : _lowerFirst(_and(l, parts));
  }

  static List<String> _slotParts(AppLocalizations l, int cells) {
    final parts = <String>[];
    if (_bitCount(cells) <= 3) {
      for (final day in weekOrder) {
        for (final slot in DaySlot.values) {
          if (cells & (1 << WeekGrid.cell(day, slot)) != 0) {
            parts.add(
              l.fmtDaySlot(
                l.fmtDayLong(_dayKeys[day]),
                l.fmtSlotInline(slot.name),
              ),
            );
          }
        }
      }
    } else {
      // Moments free on the same days share them: « sam. & dim. matin et
      // après-midi ». Groups keep the order of their first moment.
      final groups = <int, List<String>>{};
      for (final slot in DaySlot.values) {
        var days = 0;
        for (var day = 0; day < 7; day++) {
          if (cells & (1 << WeekGrid.cell(day, slot)) != 0) days |= 1 << day;
        }
        if (days != 0) (groups[days] ??= []).add(l.fmtSlotInline(slot.name));
      }
      for (final MapEntry(key: days, value: slots) in groups.entries) {
        parts.add(l.fmtDaySlot(_lowerFirst(Fmt.days(l, days)), _and(l, slots)));
      }
    }
    return parts;
  }

  /// `a`, `a et b`, `a, b et c`.
  static String _and(AppLocalizations l, List<String> items) =>
      items.length == 1
      ? items.single
      : l.fmtListAnd(items.sublist(0, items.length - 1).join(', '), items.last);

  static int _bitCount(int n) {
    var count = 0;
    for (var v = n; v != 0; v &= v - 1) {
      count++;
    }
    return count;
  }

  static String _lowerFirst(String s) =>
      s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

  /// First letter in upper case (« Il y a 3 h » at the start of a line).
  static String upperFirst(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// `1 500` — thousands grouped with no-break spaces.
  static String thousands(int n) {
    final s = n.abs().toString();
    final b = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(_nbsp);
      b.write(s[i]);
    }
    return b.toString();
  }

  /// `1 500 DA`.
  static String pay(AppLocalizations l, int amount) =>
      l.commonAmount(thousands(amount));

  /// `/ service` for a pay unit name (hour, day, service, month).
  static String per(AppLocalizations l, String unit) => l.fmtPerUnit(unit);

  /// `8h`, `8h30` (Arabic `8:00`, `8:30`); minutes since midnight.
  static String time(AppLocalizations l, int minutes) {
    final m = minutes % 1440;
    final hour = '${m ~/ 60}';
    final minute = m % 60;
    return minute == 0
        ? l.fmtHour(hour)
        : l.fmtHourMinute(hour, minute.toString().padLeft(2, '0'));
  }

  /// `8h–14h`; an end before the start is the next morning.
  static String hours(AppLocalizations l, int start, int end) =>
      l.fmtTimeRange(time(l, start), time(l, end));

  /// Weekdays of a 7-bit mask (bit 0 = Monday): `Sam. & dim.`, `Dim.–jeu.`,
  /// `Lun., mer. & ven.`, `Tous les jours`.
  static String days(AppLocalizations l, int bits) {
    bool on(int day) => bits & (1 << day) != 0;
    if (bits & 127 == 127) return l.fmtEveryDay;
    // Start on a day that follows a free day, so runs that wrap around the
    // end of the week (Fri.–sun.) stay in one piece.
    var start = -1;
    for (var i = 0; i < 7; i++) {
      if (on(weekOrder[i]) && !on(weekOrder[(i + 6) % 7])) {
        start = i;
        break;
      }
    }
    if (start < 0) return '';
    final items = <String>[];
    var run = <int>[];
    void flush() {
      if (run.length >= 3) {
        items.add(l.fmtDayRange(_short(l, run.first), _short(l, run.last)));
      } else {
        items.addAll(run.map((d) => _short(l, d)));
      }
      run = [];
    }

    for (var k = 0; k < 7; k++) {
      final day = weekOrder[(start + k) % 7];
      if (on(day)) {
        run.add(day);
      } else if (run.isNotEmpty) {
        flush();
      }
    }
    if (run.isNotEmpty) flush();
    return _capitalize(_join(l, items));
  }

  /// `12 nov.`
  static String date(AppLocalizations l, DateTime d) =>
      l.fmtDate('${d.day}', _month(l, d));

  /// `oct. 2026` (CV periods).
  static String monthYear(AppLocalizations l, DateTime d) =>
      '${_month(l, d)} ${d.year}';

  /// `Sam. 12 déc.`
  static String weekdayDate(AppLocalizations l, DateTime d) =>
      _capitalize(l.fmtWeekdayDate(_short(l, d.weekday - 1), date(l, d)));

  /// `08:00` — a time in a form box, Western digits in both languages.
  static String clock(int minutes) {
    final m = minutes % 1440;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(m ~/ 60)}:${two(m % 60)}';
  }

  /// The days part of a schedule: weekdays, `Sam. 12 déc.`, `12–14 nov.` or
  /// `28 nov. – 2 déc.`
  static String when(AppLocalizations l, Schedule s) {
    if (s.kind == ScheduleKind.recurring) return days(l, s.days);
    final a = s.dateStart!;
    final b = s.dateEnd;
    if (b == null || _sameDay(a, b)) return weekdayDate(l, a);
    if (a.year == b.year && a.month == b.month) {
      return l.fmtDateRangeSameMonth('${a.day}', '${b.day}', _month(l, a));
    }
    return l.fmtDateRange(date(l, a), date(l, b));
  }

  /// `Sam. & dim. · 8h–14h`
  static String schedule(AppLocalizations l, Schedule s) =>
      '${when(l, s)} · ${hours(l, s.start, s.end)}';

  /// `+213661987654` → `0661 98 76 54`.
  static String phone(String e164) {
    var d = e164.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('213')) d = d.substring(3);
    if (d.length != 9) return e164;
    return '0${d.substring(0, 3)} ${d.substring(3, 5)} '
        '${d.substring(5, 7)} ${d.substring(7)}';
  }

  /// `+213 661 23 45 67`: one's own number (D2), as the mockup shows it.
  static String phoneIntl(String phone) {
    var d = phone.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('213')) d = d.substring(3);
    if (d.startsWith('0')) d = d.substring(1);
    if (d.length != 9) return phone;
    return '+213 ${d.substring(0, 3)} ${d.substring(3, 5)} '
        '${d.substring(5, 7)} ${d.substring(7)}';
  }

  /// `8 km`, `< 1 km`.
  static String km(AppLocalizations l, double km) =>
      km < 1 ? l.fmtUnderOneKm : l.fmtKm('${km.round()}');

  /// `à l’instant`, `il y a 5 min`, `il y a 3 h`, `hier`, `il y a 3 j`, then
  /// the date.
  static String ago(AppLocalizations l, DateTime t, DateTime now) {
    final d = now.difference(t);
    if (d.inMinutes < 1) return l.fmtAgoNow;
    if (d.inMinutes < 60) return l.fmtAgoMinutes(d.inMinutes);
    if (d.inHours < 24) return l.fmtAgoHours(d.inHours);
    final days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
    if (days <= 1) return l.fmtYesterday;
    if (days < 30) return l.fmtAgoDays(days);
    return date(l, t);
  }

  static String _short(AppLocalizations l, int day) =>
      l.fmtDayShort(_dayKeys[day]);

  static String _month(AppLocalizations l, DateTime d) =>
      l.fmtMonth('m${d.month}');

  static String _join(AppLocalizations l, List<String> items) =>
      switch (items.length) {
        0 => '',
        1 => items.single,
        2 => l.fmtTwo(items[0], items[1]),
        _ => l.fmtList(
          items.sublist(0, items.length - 1).join(l.fmtListSeparator),
          items.last,
        ),
      };

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

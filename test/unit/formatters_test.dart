import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/core/matching/schedule.dart';
import 'package:debrjournya/core/text/formatters.dart';
import 'package:flutter/widgets.dart';
import 'package:debrjournya/core/matching/week_grid.dart';
import 'package:flutter_test/flutter_test.dart';

const nbsp = ' ';

void main() {
  final fr = lookupAppLocalizations(const Locale('fr'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  Schedule weekly(int days, int start, int end) =>
      Schedule.recurring(days: days, start: start, end: end);

  test('amounts group thousands with no-break spaces', () {
    expect(Fmt.pay(fr, 1500), '1${nbsp}500${nbsp}DA');
    expect(Fmt.pay(ar, 1500), '1${nbsp}500$nbspدج');
    expect(Fmt.pay(fr, 950), '950${nbsp}DA');
    expect(Fmt.pay(fr, 10000000), '10${nbsp}000${nbsp}000${nbsp}DA');
    expect(Fmt.per(fr, 'service'), '/ service');
    expect(Fmt.per(fr, 'hour'), '/ h');
    expect(Fmt.per(ar, 'day'), '/ يوم');
  });

  test('weekly schedules read like the mockups', () {
    expect(Fmt.schedule(fr, weekly(96, 480, 840)), 'Sam. & dim. · 8h–14h');
    expect(Fmt.schedule(fr, weekly(10, 1080, 1200)), 'Mar. & jeu. · 18h–20h');
    expect(Fmt.schedule(ar, weekly(96, 480, 840)), 'السبت والأحد · 8:00–14:00');
  });

  test('day lists: runs of 3+ days become a range, the week wraps', () {
    expect(Fmt.days(fr, 79), 'Dim.–jeu.');
    expect(Fmt.days(ar, 79), 'من الأحد إلى الخميس');
    expect(Fmt.days(fr, 21), 'Lun., mer. & ven.');
    expect(Fmt.days(ar, 21), 'الإثنين، الأربعاء والجمعة');
    expect(Fmt.days(fr, 48), 'Ven. & sam.');
    expect(Fmt.days(fr, 127), 'Tous les jours');
  });

  test('times: overnight and half hours', () {
    expect(Fmt.hours(fr, 1320, 360), '22h–6h');
    expect(Fmt.time(fr, 510), '8h30');
    expect(Fmt.time(ar, 510), '8:30');
  });

  test('single dates and date ranges', () {
    final once = Schedule.once(
      date: DateTime(2026, 11, 12),
      until: DateTime(2026, 11, 14),
      start: 540,
      end: 1020,
    );
    expect(Fmt.schedule(fr, once), '12–14 nov. · 9h–17h');
    expect(Fmt.when(ar, once), '12–14 نوفمبر');
    final single = Schedule.once(
      date: DateTime(2026, 12, 12),
      start: 540,
      end: 600,
    );
    expect(Fmt.when(fr, single), 'Sam. 12 déc.');
    expect(Fmt.when(ar, single), 'السبت 12 ديسمبر');
    final across = Schedule.once(
      date: DateTime(2026, 11, 28),
      until: DateTime(2026, 12, 2),
      start: 540,
      end: 600,
    );
    expect(Fmt.when(fr, across), '28 nov. – 2 déc.');
    expect(Fmt.when(ar, across), 'من 28 نوفمبر إلى 2 ديسمبر');
  });

  test('phone numbers are grouped as they are said', () {
    expect(Fmt.phone('+213661987654'), '0661 98 76 54');
  });

  test('time ago', () {
    final now = DateTime(2026, 11, 28, 15);
    expect(
      Fmt.ago(fr, now.subtract(const Duration(seconds: 30)), now),
      'à l’instant',
    );
    expect(
      Fmt.ago(fr, now.subtract(const Duration(minutes: 5)), now),
      'il y a 5 min',
    );
    expect(
      Fmt.ago(fr, now.subtract(const Duration(hours: 3)), now),
      'il y a 3 h',
    );
    expect(Fmt.ago(fr, DateTime(2026, 11, 27, 9), now), 'hier');
    expect(Fmt.ago(fr, DateTime(2026, 11, 25, 9), now), 'il y a 3 j');
    expect(Fmt.ago(ar, DateTime(2026, 11, 26, 9), now), 'منذ يومين');
  });

  test('distances in whole km', () {
    expect(Fmt.km(fr, 0.4), '< 1 km');
    expect(Fmt.km(fr, 7.6), '8 km');
    expect(Fmt.km(ar, 7.6), '8 كم');
  });

  group('freeSlots', () {
    int cell(int day, DaySlot slot) => 1 << WeekGrid.cell(day, slot);
    const sat = 5, sun = 6, tue = 1, thu = 3;

    test('names each free cell, Saturday first', () {
      final cells = cell(sun, DaySlot.morning) | cell(sat, DaySlot.morning);
      expect(
        Fmt.freeSlots(fr, cells),
        'Samedi matin et dimanche matin sont libres dans ton calendrier.',
      );
      expect(
        Fmt.freeSlots(ar, cells),
        'هذه الأوقات فارغة في جدولك: السبت صباحًا والأحد صباحًا.',
      );
    });

    test('one cell', () {
      expect(
        Fmt.freeSlots(fr, cell(tue, DaySlot.evening)),
        'Mardi soir est libre dans ton calendrier.',
      );
    });

    test('many cells are grouped by moment', () {
      var cells = 0;
      for (final d in [sat, sun, tue, thu]) {
        cells |= cell(d, DaySlot.evening);
      }
      cells |= cell(sat, DaySlot.afternoon);
      expect(
        Fmt.freeSlots(fr, cells),
        'Sam. après-midi et sam., dim., mar. & jeu. soir sont libres dans '
        'ton calendrier.',
      );
    });

    test('moments free on the same days share them', () {
      var cells = 0;
      for (final d in [sat, sun]) {
        cells |= cell(d, DaySlot.morning) | cell(d, DaySlot.afternoon);
      }
      expect(
        Fmt.freeSlots(fr, cells),
        'Sam. & dim. matin et après-midi sont libres dans ton calendrier.',
      );
      expect(Fmt.freeSlots(ar, cells), contains('صباحًا وبعد الظهر'));
      expect(Fmt.freeSlots(ar, cells), startsWith('هذه الأوقات'));
    });
  });

  test('upperFirst: « Il y a 3 h » at the start of a line', () {
    expect(Fmt.upperFirst('il y a 3 h'), 'Il y a 3 h');
    expect(Fmt.upperFirst('hier'), 'Hier');
    expect(Fmt.upperFirst(''), '');
    expect(Fmt.upperFirst('منذ 3 ساعات'), 'منذ 3 ساعات');
  });

  test('phoneIntl: the international form for one’s own number (D2)', () {
    expect(Fmt.phoneIntl('+213661234567'), '+213 661 23 45 67');
    expect(Fmt.phoneIntl('0661234567'), '+213 661 23 45 67');
    expect(Fmt.phoneIntl('12345'), '12345');
  });
}

// Parity with lib/core/matching (test/unit/matching_test.dart): former
// rules.sql cases 100–113.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { availability, matchScore, postWeekdays, skillsFit } from '../../src/lib/match';

const r6 = (x: number) => Math.round(x * 1e6) / 1e6;

test('100–101 weekend 8–14 vs Sat+Sun mornings = 480/720, cells = those mornings', () => {
  const a = availability(96, '08:00', '14:00', 17825792);
  assert.equal(r6(a.fit), 0.666667);
  assert.equal(a.cells, 17825792);
});

test('102 + Saturday afternoon = 600/720', () => {
  assert.equal(r6(availability(96, '08:00', '14:00', 19922944).fit), 0.833333);
});

test('103–105 overnight posts', () => {
  assert.equal(availability(16, '22:00', '06:00', 524288).fit, 1);
  assert.equal(availability(16, '22:00', '06:00', 8388608).fit, 0);
  assert.equal(r6(availability(16, '23:00', '09:00', 1048576).fit), 0.1);
});

test('106–108 early Monday vs Monday morning / Sunday night', () => {
  assert.equal(availability(1, '05:00', '09:00', 1).fit, 0.25);
  const a = availability(1, '05:00', '09:00', 134217728);
  assert.equal(a.fit, 0.25);
  assert.equal(a.cells, 134217728);
  assert.equal(availability(1, '05:00', '09:00', 134217729).fit, 0.5);
});

test('109–111 single-date posts: their weekdays', () => {
  const once = (date_start: string, date_end: string) =>
    postWeekdays({ schedule: 'once', date_start, date_end, days: 0, start_time: '09:00', end_time: '17:00' });
  assert.equal(once('2026-11-12', '2026-11-14'), 56);
  assert.equal(availability(56, '09:00', '17:00', 35791394).fit, 0.625);
  assert.equal(once('2026-12-01', '2026-12-20'), 127);
});

test('112 skills: none required = 1, half = 0.5, case-blind custom, none owned = 0', () => {
  assert.equal(skillsFit([], ['service']), 1);
  assert.equal(skillsFit(['service', 'cashier'], ['service']), 0.5);
  assert.equal(skillsFit(['~Photo'], ['~photo']), 1);
  assert.equal(skillsFit(['barista'], []), 0);
});

test('113 score rounding (58, 100, 0, 0)', () => {
  assert.deepEqual(
    [matchScore(480 / 720, 0.5, 7.5), matchScore(1, 1, 0), matchScore(0, 0, 15), matchScore(0, 0, 40)],
    [58, 100, 0, 0],
  );
});

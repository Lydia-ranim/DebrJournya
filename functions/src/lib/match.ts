// Match % (CLAUDE.md §3), same maths as lib/core/matching/match.dart and the
// former SQL (private.availability, skills_fit, match_score, post_weekdays).
import { daysBetween, minutes, weekday, addDays } from './time';

/** « Pour toi » and C8 radius (feedMaxKm). */
export const FEED_MAX_KM = 30;

export interface Schedule {
  schedule: 'once' | 'recurring';
  date_start: string | null;
  date_end: string | null;
  days: number;
  start_time: string;
  end_time: string;
}

/** Weekdays a post happens on (bit 0 = Monday). */
export function postWeekdays(s: Schedule): number {
  if (s.schedule === 'recurring') return s.days;
  const start = s.date_start!;
  const n = daysBetween(start, s.date_end ?? start) + 1;
  if (n >= 7) return 127;
  let bits = 0;
  for (let i = 0; i < n; i++) bits |= 1 << weekday(addDays(start, i));
  return bits;
}

const SLOT_A = [480, 720, 1020, 1320];
const SLOT_B = [720, 1020, 1320, 1800];

/** Share of the post's minutes inside the free slots, and the grid cells used. */
export function availability(
  weekdays: number,
  startTime: string,
  endTime: string,
  grid: number,
): { fit: number; cells: number } {
  const s = minutes(startTime);
  let e = minutes(endTime);
  if (e <= s) e += 1440;
  let total = 0;
  let free = 0;
  let cells = 0;
  for (let d = 0; d < 7; d++) {
    if ((weekdays & (1 << d)) === 0) continue;
    total += e - s;
    for (let o = -1; o <= 1; o++) {
      const dd = (((d + o) % 7) + 7) % 7;
      for (let sl = 0; sl < 4; sl++) {
        const ov = Math.min(e, o * 1440 + SLOT_B[sl]) - Math.max(s, o * 1440 + SLOT_A[sl]);
        const bit = 1 << (dd * 4 + sl);
        if (ov > 0 && (grid & bit) !== 0) {
          free += ov;
          cells |= bit;
        }
      }
    }
  }
  return { fit: total === 0 ? 0 : free / total, cells };
}

export function postAvailability(p: Schedule, grid: number) {
  return availability(postWeekdays(p), p.start_time, p.end_time, grid);
}

/** Share of the required skills owned (1 when none required), case-blind. */
export function skillsFit(required: string[] | undefined, owned: string[] | undefined): number {
  if (!required || required.length === 0) return 1;
  const mine = new Set((owned ?? []).map((s) => s.toLowerCase()));
  return required.filter((r) => mine.has(r.toLowerCase())).length / required.length;
}

/** Postgres round(): halves away from zero. */
function pgRound(x: number): number {
  return Math.sign(x) * Math.round(Math.abs(x));
}

export function matchScore(fit: number, skills: number, km: number): number {
  return pgRound(100 * (0.5 * fit + 0.3 * skills + 0.2 * Math.max(0, 1 - km / 15)));
}

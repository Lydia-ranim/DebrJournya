// What the former SQL computed for a post: past or not, open or not.
import { today } from './time';
import type { Row } from './db';

/** A single-date post whose (last) date is over. */
export function isPast(p: Row, day: string = today()): boolean {
  return p.schedule === 'once' && String(p.date_end ?? p.date_start) < day;
}

/** Open and not over: what the feed and the 3-post limit count. */
export function isLive(p: Row, day: string = today()): boolean {
  return p.status === 'open' && !isPast(p, day);
}

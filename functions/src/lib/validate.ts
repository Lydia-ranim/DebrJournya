// The former table constraints, as checks on what the app sends. Each failure
// carries the constraint's name, as Postgres did (the app matches some of them:
// safe_text_no_contact, posts_pay…).
import { commune } from './geo';
import { invalid, type Row, strings } from './db';
import { hasContactInfo } from './text';
import { addDays, isDate, normTime } from './time';

const LANGS = ['ar', 'fr', 'en', 'ber'];

function str(v: unknown, field: string): string {
  if (typeof v !== 'string') throw invalid(`${field}_check`);
  return v;
}

/** safe_text: no phone, e-mail, link or @handle. */
function safe(v: string): string {
  if (hasContactInfo(v)) throw invalid('safe_text_no_contact');
  return v;
}

function len(v: string, min: number, max: number, name: string, trim = true): void {
  const n = [...(trim ? v.trim() : v)].length;
  if (n < min || n > max) throw invalid(name);
}

function int(v: unknown, min: number, max: number, name: string): number {
  if (typeof v !== 'number' || !Number.isInteger(v) || v < min || v > max) throw invalid(name);
  return v;
}

function oneOf<T extends string>(v: unknown, values: readonly T[], name: string): T {
  if (typeof v !== 'string' || !values.includes(v as T)) throw invalid(name);
  return v as T;
}

function subset(v: unknown, values: string[], name: string): string[] {
  const list = v == null ? [] : v;
  if (!Array.isArray(list) || list.some((x) => typeof x !== 'string' || !values.includes(x))) {
    throw invalid(name);
  }
  return [...new Set(list as string[])];
}

function bool(v: unknown, name: string, fallback?: boolean): boolean {
  if (v == null && fallback !== undefined) return fallback;
  if (typeof v !== 'boolean') throw invalid(name);
  return v;
}

function communeId(v: unknown, name: string): number {
  if (!commune(v)) throw invalid(name);
  return v as number;
}

/** Up to 10 skills, 400 characters in all, no contact details. */
function skills(v: unknown, name: string): string[] {
  const list = v == null ? [] : v;
  if (!Array.isArray(list) || list.some((x) => typeof x !== 'string')) throw invalid(name);
  const s = list as string[];
  if (s.length > 10 || [...s.join('')].length > 400 || hasContactInfo(s.join(' | '))) {
    throw invalid(name);
  }
  return s;
}

/** profiles_phone_format: +213 then 5, 6 or 7 and 8 digits; empty = none. */
export function phone(v: unknown): string | null {
  if (v == null || v === '') return null;
  if (typeof v !== 'string' || !/^\+213[567][0-9]{8}$/.test(v)) throw invalid('profiles_phone_format');
  return v;
}

export function studentProfile(r: Row): Row {
  const fullName = safe(str(r.full_name, 'full_name'));
  len(fullName, 2, 60, 'student_profiles_full_name_check');
  const university = safe(str(r.university, 'university'));
  len(university, 1, 120, 'student_profiles_university_check');
  const field = safe(str(r.field_of_study, 'field_of_study'));
  len(field, 1, 80, 'student_profiles_field_of_study_check');
  const bio = safe(r.bio == null ? '' : str(r.bio, 'bio'));
  len(bio, 0, 160, 'student_profiles_bio_check', false);
  return {
    full_name: fullName,
    university,
    field_of_study: field,
    study_year: oneOf(r.study_year, ['l1', 'l2', 'l3', 'm1', 'm2', 'phd', 'other'], 'student_profiles_study_year_check'),
    commune_id: communeId(r.commune_id, 'student_profiles_commune_id_fkey'),
    languages: subset(r.languages, LANGS, 'student_profiles_languages_check'),
    bio,
    skills: skills(r.skills, 'student_profiles_skills_check'),
    work_types: subset(r.work_types, ['part_time', 'full_time', 'contract'], 'student_profiles_work_types_check'),
    availability: int(r.availability ?? 0, 0, 268435455, 'student_profiles_availability_check'),
    onboarded: bool(r.onboarded, 'student_profiles_onboarded_check', false),
    visible_to_employers: bool(r.visible_to_employers, 'student_profiles_visible_check', true),
  };
}

export function employerProfile(r: Row): Row {
  const name = safe(str(r.name, 'name'));
  len(name, 2, 60, 'employer_profiles_name_check');
  const address = safe(str(r.address, 'address'));
  len(address, 3, 120, 'employer_profiles_address_check');
  const description = safe(r.description == null ? '' : str(r.description, 'description'));
  len(description, 0, 300, 'employer_profiles_description_check', false);
  return {
    name,
    activity: oneOf(r.activity, ['food', 'shop', 'association', 'events', 'individual', 'other'], 'employer_profiles_activity_check'),
    commune_id: communeId(r.commune_id, 'employer_profiles_commune_id_fkey'),
    address,
    description,
  };
}

/** The fields of a post the employer chooses (not status or counters). */
export function postFields(r: Row): Row {
  const title = safe(str(r.title, 'title'));
  len(title, 3, 80, 'posts_title_check');
  const address = safe(str(r.address, 'address'));
  len(address, 3, 120, 'posts_address_check');
  const description = safe(r.description == null ? '' : str(r.description, 'description'));
  len(description, 0, 1000, 'posts_description_length', false);
  const kind = oneOf(r.kind, ['job', 'mission', 'event'], 'posts_kind_check');
  const paid = bool(r.paid, 'posts_paid_check');
  const payAmount = r.pay_amount == null ? null : int(r.pay_amount, 1, 10000000, 'posts_pay_amount_check');
  const payUnit = r.pay_unit == null ? null : oneOf(r.pay_unit, ['hour', 'day', 'service', 'month'], 'posts_pay_unit_check');
  if (!((paid && payAmount != null && payUnit != null) || (!paid && payAmount == null && payUnit == null))) {
    throw invalid('posts_pay');
  }
  if (!paid && kind !== 'event') throw invalid('posts_unpaid_events_only');
  const schedule = oneOf(r.schedule, ['once', 'recurring'], 'posts_schedule_check');
  const dateStart = r.date_start == null ? null : r.date_start;
  const dateEnd = r.date_end == null ? null : r.date_end;
  if ((dateStart != null && !isDate(dateStart)) || (dateEnd != null && !isDate(dateEnd))) {
    throw invalid('posts_schedule');
  }
  const days = int(r.days ?? 0, 0, 127, 'posts_days_check');
  const okSchedule =
    (schedule === 'once' &&
      dateStart != null &&
      days === 0 &&
      (dateEnd == null || (dateEnd >= dateStart && dateEnd <= addDays(dateStart as string, 60)))) ||
    (schedule === 'recurring' && days > 0 && dateStart == null && dateEnd == null);
  if (!okSchedule) throw invalid('posts_schedule');
  const start = normTime(r.start_time);
  const end = normTime(r.end_time);
  if (!start || !end) throw invalid('posts_times');
  if (start === end) throw invalid('posts_times');
  return {
    kind,
    title,
    category: oneOf(r.category, ['service', 'events', 'tutoring', 'sales', 'other'], 'posts_category_check'),
    paid,
    pay_amount: payAmount,
    pay_unit: payUnit,
    schedule,
    date_start: dateStart,
    date_end: dateEnd,
    days,
    start_time: start,
    end_time: end,
    commune_id: communeId(r.commune_id, 'posts_commune_id_fkey'),
    address,
    places: int(r.places, 1, 50, 'posts_places_check'),
    skills: skills(r.skills, 'posts_skills_check'),
    languages: subset(r.languages, LANGS, 'posts_languages_check'),
    description,
  };
}

/** The message of an application (≤ 300, no contact details). */
export function applicationMessage(v: unknown): string {
  const m = v == null ? '' : str(v, 'message');
  safe(m);
  len(m, 0, 300, 'applications_message_check', false);
  return m;
}

export { strings };

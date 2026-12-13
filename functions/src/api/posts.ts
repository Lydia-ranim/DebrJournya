// Posts: the student feed (B4, B7), the employer's posts (C3–C5) and the C3
// Aperçu count. Former SQL: public.feed, employer_posts, available_students,
// check_new_post, guard_post_update.
import { C, db, denied, FieldValue, getMany, iso, millis, rule, type Row, strings } from '../lib/db';
import { commune, km } from '../lib/geo';
import { FEED_MAX_KM, matchScore, postAvailability, skillsFit, type Schedule } from '../lib/match';
import { isLive, isPast } from '../lib/posts';
import { fold } from '../lib/text';
import { today } from '../lib/time';
import * as v from '../lib/validate';

const MAX_OPEN_POSTS = 3;

/** The columns of a post the app reads (Post.fromRow), without the extras. */
function postRow(id: string, p: Row, day: string): Row {
  return {
    id,
    employer_id: p.employer_id,
    kind: p.kind,
    title: p.title,
    category: p.category,
    paid: p.paid,
    pay_amount: p.pay_amount ?? null,
    pay_unit: p.pay_unit ?? null,
    schedule: p.schedule,
    date_start: p.date_start ?? null,
    date_end: p.date_end ?? null,
    days: p.days ?? 0,
    start_time: p.start_time,
    end_time: p.end_time,
    commune_id: p.commune_id,
    address: p.address,
    places: p.places,
    accepted_count: p.accepted_count ?? 0,
    skills: strings(p.skills),
    languages: strings(p.languages),
    description: p.description ?? '',
    status: p.status,
    created_at: iso(p.created_at),
    is_past: isPast(p, day),
  };
}

interface FeedQuery {
  p_kind?: string | null;
  p_for_you?: boolean | null;
  p_category?: string | null;
  p_search?: string | null;
  p_communes?: number[] | null;
  p_id?: string | null;
  p_limit?: number | null;
  p_offset?: number | null;
}

/** B4 feed, and B7/B8 details when p_id is set (any post the caller may see). */
export async function feed(uid: string, q: FeedQuery): Promise<Row[]> {
  const day = today();
  const [meSnap, appsSnap] = await Promise.all([
    db.collection(C.students).doc(uid).get(),
    db.collection(C.applications).where('student_id', '==', uid).select('post_id').get(),
  ]);
  const me = meSnap.data();
  const myPlace = me ? commune(me.commune_id) : undefined;
  const applied = new Set(appsSnap.docs.map((d) => d.get('post_id') as string));

  let posts: [string, Row][];
  if (q.p_id) {
    const snap = await db.collection(C.posts).doc(q.p_id).get();
    if (!snap.exists) return [];
    const p = snap.data() as Row;
    // What the former RLS let the caller read: open, own, or applied to.
    if (!(p.status === 'open' || p.employer_id === uid || applied.has(snap.id))) return [];
    posts = [[snap.id, p]];
  } else {
    const snap = await db.collection(C.posts).where('status', '==', 'open').get();
    posts = snap.docs.map((d) => [d.id, d.data() as Row] as [string, Row]).filter(([, p]) => isLive(p, day));
    if (q.p_kind) posts = posts.filter(([, p]) => p.kind === q.p_kind);
    if (q.p_category) posts = posts.filter(([, p]) => p.category === q.p_category);
  }

  const employers = await getMany(C.employers, posts.map(([, p]) => p.employer_id as string));
  posts = posts.filter(([, p]) => employers.has(p.employer_id as string));

  const search = (q.p_search ?? '').trim();
  if (!q.p_id && search !== '') {
    const needle = fold(search);
    const communes = new Set(q.p_communes ?? []);
    posts = posts.filter(([, p]) => {
      const e = employers.get(p.employer_id as string)!;
      const hay = fold([p.title, p.description, e.name].filter((x) => x != null && x !== '').join(' '));
      return hay.includes(needle) || communes.has(p.commune_id as number);
    });
  }

  const forYou = q.p_for_you === true && !q.p_id;
  const scored = posts.map(([id, p]) => {
    const e = employers.get(p.employer_id as string)!;
    const place = commune(p.commune_id);
    const dist = myPlace && place ? km(myPlace.lat, myPlace.lng, place.lat, place.lng) : null;
    const av = postAvailability(p as unknown as Schedule, (me?.availability as number) ?? 0);
    const sk = skillsFit(strings(p.skills), strings(me?.skills));
    return {
      row: {
        ...postRow(id, p, day),
        employer_name: e.name,
        employer_verified: e.verified === true,
        distance_km: dist,
        match: dist == null ? null : matchScore(av.fit, sk, dist),
        matching_cells: av.cells,
        applied: applied.has(id),
      } as Row,
      fit: av.fit,
      dist,
      rank: matchScore(av.fit, sk, dist ?? 99),
      created: millis(p.created_at),
    };
  });

  const shown = forYou ? scored.filter((s) => s.fit > 0 && (s.dist == null || s.dist <= FEED_MAX_KM)) : scored;
  shown.sort((a, b) => (forYou ? b.rank - a.rank : 0) || b.created - a.created);
  const limit = Math.min(Math.max(q.p_limit ?? 50, 1), 100);
  const offset = Math.max(q.p_offset ?? 0, 0);
  return shown.slice(offset, offset + limit).map((s) => s.row);
}

/** C4: the employer's posts, newest first, with applicant counts. */
export async function employerPosts(uid: string): Promise<Row[]> {
  const day = today();
  const [posts, apps] = await Promise.all([
    db.collection(C.posts).where('employer_id', '==', uid).orderBy('created_at', 'desc').get(),
    db.collection(C.applications).where('employer_id', '==', uid).select('post_id', 'status').get(),
  ]);
  const counts = new Map<string, { all: number; fresh: number }>();
  for (const a of apps.docs) {
    const c = counts.get(a.get('post_id')) ?? { all: 0, fresh: 0 };
    c.all += 1;
    if (a.get('status') === 'sent') c.fresh += 1;
    counts.set(a.get('post_id'), c);
  }
  return posts.docs.map((d) => {
    const row = postRow(d.id, d.data(), day);
    delete row.employer_id;
    return { ...row, applicants: counts.get(d.id)?.all ?? 0, new_applicants: counts.get(d.id)?.fresh ?? 0 };
  });
}

/** C3 « Publier ». Returns the new post's id. */
export async function createPost(uid: string, data: Row): Promise<{ id: string }> {
  const fields = v.postFields((data.post ?? {}) as Row);
  const day = today();
  const ref = db.collection(C.posts).doc();
  await db.runTransaction(async (tx) => {
    const profileRef = db.collection(C.profiles).doc(uid);
    const [employer, profile, mine] = await Promise.all([
      tx.get(db.collection(C.employers).doc(uid)),
      tx.get(profileRef),
      tx.get(db.collection(C.posts).where('employer_id', '==', uid).where('status', '==', 'open')),
    ]);
    if (!employer.exists) throw rule('employer_profile_missing');
    if (profile.data()?.phone == null) throw rule('profile_incomplete');
    if (!fields.paid && employer.get('verified') !== true) throw rule('unpaid_needs_verification');
    if (isPast(fields, day)) throw rule('post_in_past');
    if (mine.docs.filter((d) => isLive(d.data(), day)).length >= MAX_OPEN_POSTS) {
      throw rule('post_limit_reached');
    }
    // Writing the caller's profile makes two posts published at once queue
    // up here, so neither passes the limit unseen (former advisory lock).
    tx.update(profileRef, { updated_at: FieldValue.serverTimestamp() });
    tx.create(ref, {
      ...fields,
      employer_id: uid,
      status: 'open',
      accepted_count: 0,
      created_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp(),
    });
  });
  return { id: ref.id };
}

const LOCKED_ONCE_ACCEPTED = ['paid', 'pay_amount', 'pay_unit', 'schedule', 'date_start', 'date_end', 'days', 'start_time', 'end_time'];
const EDITABLE = ['title', 'category', ...LOCKED_ONCE_ACCEPTED, 'commune_id', 'address', 'places', 'skills', 'languages', 'description'];

const same = (a: unknown, b: unknown) => JSON.stringify(a ?? null) === JSON.stringify(b ?? null);

/** F4 « Modifier »: the type never changes; once someone is accepted the
 *  dates, hours and pay stay; places never below the accepted count. */
export async function updatePost(uid: string, data: Row): Promise<null> {
  const id = String(data.id ?? '');
  const day = today();
  await db.runTransaction(async (tx) => {
    const ref = db.collection(C.posts).doc(id);
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get('employer_id') !== uid) throw denied('post not found');
    const old = snap.data() as Row;
    const fields = v.postFields({ ...((data.post ?? {}) as Row), kind: old.kind });
    if (EDITABLE.every((k) => same(fields[k], old[k]))) return;
    if (old.status === 'closed') throw rule('post_not_open');
    const accepted = (old.accepted_count as number) ?? 0;
    if (accepted > 0 && LOCKED_ONCE_ACCEPTED.some((k) => !same(fields[k], old[k]))) {
      throw rule('post_has_accepted');
    }
    if ((fields.places as number) < accepted) throw rule('places_below_accepted');
    if (!fields.paid && old.paid) {
      const employer = await tx.get(db.collection(C.employers).doc(uid));
      if (employer.get('verified') !== true) throw rule('unpaid_needs_verification');
    }
    if (isPast(fields, day)) throw rule('post_in_past');
    const update: Row = {};
    for (const k of EDITABLE) update[k] = fields[k];
    tx.update(ref, {
      ...update,
      status: accepted >= (fields.places as number) ? 'filled' : 'open',
      updated_at: FieldValue.serverTimestamp(),
    });
  });
  return null;
}

/** C5 « Clôturer ». A closed post stays closed. */
export async function closePost(uid: string, data: Row): Promise<null> {
  const ref = db.collection(C.posts).doc(String(data.id ?? ''));
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get('employer_id') !== uid) throw denied('post not found');
    if (snap.get('status') === 'closed') return;
    tx.update(ref, { status: 'closed', updated_at: FieldValue.serverTimestamp() });
  });
  return null;
}

/** C3 Aperçu: students within 10 km free on these slots (a count only). */
export async function availableStudents(uid: string, data: Row): Promise<number> {
  const role = (await db.collection(C.profiles).doc(uid).get()).get('role');
  if (role !== 'employer') return 0;
  const place = commune(data.p_commune);
  if (!place) return 0;
  const s: Schedule = {
    schedule: data.p_schedule === 'once' ? 'once' : 'recurring',
    date_start: (data.p_date_start as string) ?? null,
    date_end: (data.p_date_end as string) ?? null,
    days: Number(data.p_days ?? 0),
    start_time: String(data.p_start ?? '').slice(0, 5),
    end_time: String(data.p_end ?? '').slice(0, 5),
  };
  if (!/^\d\d:\d\d$/.test(s.start_time) || !/^\d\d:\d\d$/.test(s.end_time)) return 0;
  const students = await db.collection(C.students).where('onboarded', '==', true).select('commune_id', 'availability').get();
  let n = 0;
  for (const d of students.docs) {
    const c = commune(d.get('commune_id'));
    if (!c || km(c.lat, c.lng, place.lat, place.lng) > 10) continue;
    if (postAvailability(s, d.get('availability') ?? 0).fit > 0) n += 1;
  }
  return n;
}

// C8 « Candidats suggérés » and invitations (B10 « Invitations »). Former SQL:
// post_suggestions, can_invite, my_invitations.
import { C, db, denied, FieldValue, getMany, iso, millis, type Row, strings } from '../lib/db';
import { commune, km } from '../lib/geo';
import { FEED_MAX_KM, matchScore, postAvailability, skillsFit, type Schedule } from '../lib/match';
import { isLive } from '../lib/posts';
import { shortName } from '../lib/text';
import { today } from '../lib/time';
import { applicationId } from './applications';

/** For the caller's open post: visible, onboarded students ≤ 30 km, free on
 *  some of its slots, who haven't applied. Best match, then nearest; 30 max. */
export async function postSuggestions(uid: string, data: Row): Promise<Row[]> {
  const postId = String(data.p_post ?? '');
  const post = postId ? await db.collection(C.posts).doc(postId).get() : null;
  const p = post?.data();
  if (!p || p.employer_id !== uid || !isLive(p, today())) return [];
  const place = commune(p.commune_id);
  if (!place) return [];
  const [students, apps, invites] = await Promise.all([
    db.collection(C.students).where('onboarded', '==', true).where('visible_to_employers', '==', true).get(),
    db.collection(C.applications).where('post_id', '==', postId).select('student_id').get(),
    db.collection(C.invitations).where('post_id', '==', postId).select('student_id').get(),
  ]);
  const applied = new Set(apps.docs.map((d) => d.get('student_id')));
  const invited = new Set(invites.docs.map((d) => d.get('student_id')));
  const rows: (Row & { _km: number })[] = [];
  for (const d of students.docs) {
    if (applied.has(d.id)) continue;
    const s = d.data();
    const c = commune(s.commune_id);
    if (!c) continue;
    const dist = km(c.lat, c.lng, place.lat, place.lng);
    const av = postAvailability(p as Schedule, s.availability ?? 0);
    if (dist > FEED_MAX_KM || av.fit <= 0) continue;
    rows.push({
      student_id: d.id,
      short_name: shortName(String(s.full_name ?? '')),
      field_of_study: s.field_of_study,
      study_year: s.study_year,
      commune_id: s.commune_id,
      match: matchScore(av.fit, skillsFit(strings(p.skills), strings(s.skills)), dist),
      matching_cells: av.cells,
      invited: invited.has(d.id),
      _km: dist,
    });
  }
  rows.sort((a, b) => (b.match as number) - (a.match as number) || a._km - b._km);
  return rows.slice(0, 30).map(({ _km, ...r }) => r);
}

/** « Inviter à postuler »: only a student C8 shows for that post. */
export async function invite(uid: string, data: Row): Promise<null> {
  const postId = String(data.post_id ?? '');
  const studentId = String(data.student_id ?? '');
  const shown = await postSuggestions(uid, { p_post: postId });
  if (!shown.some((s) => s.student_id === studentId)) throw denied('cannot invite this student');
  await db
    .collection(C.invitations)
    .doc(applicationId(postId, studentId))
    .create({ post_id: postId, student_id: studentId, created_at: FieldValue.serverTimestamp() })
    .catch((e: { code?: number }) => {
      if (e.code !== 6) throw e; // already invited
    });
  return null;
}

/** B10 « Invitations »: open posts the student was invited to and hasn't applied to. */
export async function myInvitations(uid: string): Promise<Row[]> {
  const day = today();
  const [invites, apps] = await Promise.all([
    db.collection(C.invitations).where('student_id', '==', uid).orderBy('created_at', 'desc').get(),
    db.collection(C.applications).where('student_id', '==', uid).select('post_id').get(),
  ]);
  const applied = new Set(apps.docs.map((d) => d.get('post_id')));
  const posts = await getMany(C.posts, invites.docs.map((i) => i.get('post_id')));
  const employers = await getMany(C.employers, [...posts.values()].map((p) => p.employer_id as string));
  const out: Row[] = [];
  for (const i of invites.docs) {
    const postId = i.get('post_id');
    const p = posts.get(postId);
    const e = p && employers.get(p.employer_id as string);
    if (!p || !e || !isLive(p, day) || applied.has(postId)) continue;
    out.push({
      post_id: postId,
      title: p.title,
      kind: p.kind,
      employer_name: e.name,
      employer_verified: e.verified === true,
      commune_id: p.commune_id,
      created_at: iso(i.get('created_at')),
    });
  }
  return out.sort((a, b) => millis(b.created_at) - millis(a.created_at));
}

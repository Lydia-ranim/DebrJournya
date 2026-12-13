// Applications: a student's (B9, B10), those an employer receives (C6, C7),
// and the phone revealed after acceptance (D3). Former SQL:
// check_new_application, on_application_update, my_applications,
// post_applicants, application_contact, notify_application_*.
import { C, db, denied, FieldValue, getMany, invalid, iso, rule, type Row, strings } from '../lib/db';
import { kmBetween } from '../lib/geo';
import { matchScore, postAvailability, skillsFit, type Schedule } from '../lib/match';
import { isLive, isPast } from '../lib/posts';
import { today } from '../lib/time';
import * as v from '../lib/validate';

/** One application per student and post (former applications_once). */
export const applicationId = (postId: string, studentId: string) => `${postId}_${studentId}`;

function notification(userId: string, kind: string, applicationId: string, postId: string, postTitle: unknown): Row {
  return {
    user_id: userId,
    kind,
    application_id: applicationId,
    post_id: postId,
    post_title: postTitle,
    created_at: FieldValue.serverTimestamp(),
    read_at: null,
  };
}

/** B9 « Envoyer ». */
export async function apply(uid: string, data: Row): Promise<null> {
  const postId = String(data.post_id ?? '');
  const message = v.applicationMessage(typeof data.message === 'string' ? data.message.trim() : data.message);
  const cvLanguage = data.cv_language ?? null;
  if (cvLanguage !== null && cvLanguage !== 'fr' && cvLanguage !== 'ar') throw invalid('applications_cv_language');
  const cvFile = data.cv_file === true;
  if (cvFile && cvLanguage !== null) throw invalid('applications_cv_one');
  if (!postId) throw rule('post_not_open');
  const day = today();
  await db.runTransaction(async (tx) => {
    const postRef = db.collection(C.posts).doc(postId);
    const appRef = db.collection(C.applications).doc(applicationId(postId, uid));
    const [post, student, profile, existing] = await Promise.all([
      tx.get(postRef),
      tx.get(db.collection(C.students).doc(uid)),
      tx.get(db.collection(C.profiles).doc(uid)),
      tx.get(appRef),
    ]);
    const s = student.data();
    if (cvFile && s?.cv_file_name == null) throw rule('cv_file_missing');
    const p = post.data();
    if (!p || !isLive(p, day)) throw rule('post_not_open');
    if ((p.accepted_count ?? 0) >= p.places) throw rule('post_full');
    if (!s || s.onboarded !== true || profile.data()?.phone == null) throw rule('profile_incomplete');
    if (existing.exists) throw rule('applications_once');
    const av = postAvailability(p as Schedule, s.availability ?? 0);
    const dist = kmBetween(s.commune_id, p.commune_id) ?? 99;
    tx.create(appRef, {
      post_id: postId,
      student_id: uid,
      employer_id: p.employer_id,
      message,
      status: 'sent',
      match: matchScore(av.fit, skillsFit(strings(p.skills), strings(s.skills)), dist),
      cv_language: cvLanguage,
      cv_file: cvFile,
      created_at: FieldValue.serverTimestamp(),
      viewed_at: null,
      decided_at: null,
    });
    tx.create(
      db.collection(C.notifications).doc(),
      notification(p.employer_id, 'application_received', appRef.id, postId, p.title),
    );
  });
  return null;
}

/** B10: the student's applications, newest first. */
export async function myApplications(uid: string): Promise<Row[]> {
  const day = today();
  const apps = await db.collection(C.applications).where('student_id', '==', uid).orderBy('created_at', 'desc').get();
  const posts = await getMany(C.posts, apps.docs.map((a) => a.get('post_id')));
  const employers = await getMany(C.employers, [...posts.values()].map((p) => p.employer_id as string));
  const out: Row[] = [];
  for (const a of apps.docs) {
    const p = posts.get(a.get('post_id'));
    const e = p && employers.get(p.employer_id as string);
    if (!p || !e) continue;
    out.push({
      id: a.id,
      post_id: a.get('post_id'),
      status: a.get('status'),
      message: a.get('message') ?? '',
      match: a.get('match') ?? 0,
      created_at: iso(a.get('created_at')),
      decided_at: iso(a.get('decided_at')),
      title: p.title,
      kind: p.kind,
      employer_id: p.employer_id,
      employer_name: e.name,
      employer_verified: e.verified === true,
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
      post_status: p.status,
      is_past: isPast(p, day),
    });
  }
  return out;
}

/** C6 / C7: applicants of one of my posts, or of all of them (no phone or e-mail). */
export async function postApplicants(uid: string, data: Row): Promise<Row[]> {
  let q = db.collection(C.applications).where('employer_id', '==', uid);
  if (data.p_post) q = q.where('post_id', '==', String(data.p_post));
  const apps = await q.orderBy('created_at', 'desc').get();
  const [posts, students] = await Promise.all([
    getMany(C.posts, apps.docs.map((a) => a.get('post_id'))),
    getMany(C.students, apps.docs.map((a) => a.get('student_id'))),
  ]);
  const out: Row[] = [];
  for (const a of apps.docs) {
    const p = posts.get(a.get('post_id'));
    const s = students.get(a.get('student_id'));
    if (!p || !s || p.employer_id !== uid) continue;
    out.push({
      id: a.id,
      post_id: a.get('post_id'),
      post_title: p.title,
      student_id: a.get('student_id'),
      full_name: s.full_name,
      university: s.university,
      field_of_study: s.field_of_study,
      study_year: s.study_year,
      commune_id: s.commune_id,
      languages: strings(s.languages),
      skills: strings(s.skills),
      bio: s.bio ?? '',
      message: a.get('message') ?? '',
      status: a.get('status'),
      match: a.get('match') ?? 0,
      created_at: iso(a.get('created_at')),
      matching_cells: postAvailability(p as unknown as Schedule, (s.availability as number) ?? 0).cells,
      post_skills: strings(p.skills),
      cv_language: a.get('cv_language') ?? null,
      cv_file: a.get('cv_file') === true,
    });
  }
  return out;
}

const NEXT: Record<string, string[]> = {
  sent: ['viewed', 'accepted', 'declined'],
  viewed: ['accepted', 'declined'],
};

/** Employer side: sent → viewed → accepted / declined. Accepting takes a
 *  place; the last place marks the post « Pourvue ». */
async function moveTo(uid: string, id: string, status: 'viewed' | 'accepted' | 'declined'): Promise<null> {
  await db.runTransaction(async (tx) => {
    const ref = db.collection(C.applications).doc(id);
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get('employer_id') !== uid) throw denied('application not found');
    const a = snap.data() as Row;
    const postRef = db.collection(C.posts).doc(a.post_id as string);
    const post = await tx.get(postRef);
    if (a.status === status) return;
    if (!(NEXT[a.status as string] ?? []).includes(status)) throw rule('invalid_transition');
    const now = FieldValue.serverTimestamp();
    if (status === 'viewed') {
      tx.update(ref, { status, viewed_at: now });
      return;
    }
    const p = post.data();
    if (status === 'accepted') {
      if (!p || p.status !== 'open') throw rule('post_not_open');
      const count = (p.accepted_count ?? 0) as number;
      if (count >= p.places) throw rule('post_full');
      tx.update(postRef, {
        accepted_count: count + 1,
        status: count + 1 >= p.places ? 'filled' : p.status,
        updated_at: now,
      });
    }
    tx.update(ref, { status, decided_at: now, viewed_at: a.viewed_at ?? now });
    tx.create(
      db.collection(C.notifications).doc(),
      notification(a.student_id as string, `application_${status}`, id, a.post_id as string, p?.title ?? ''),
    );
  });
  return null;
}

export const markViewed = (uid: string, data: Row) => moveTo(uid, String(data.id ?? ''), 'viewed');

export const decide = (uid: string, data: Row) =>
  moveTo(uid, String(data.id ?? ''), data.accept === true ? 'accepted' : 'declined');

/** D3: the other side's name and phone, only once the application is accepted. */
export async function applicationContact(uid: string, data: Row): Promise<Row[]> {
  const a = (await db.collection(C.applications).doc(String(data.p_application ?? '')).get()).data();
  if (!a || a.status !== 'accepted') return [];
  const employerSide = a.employer_id === uid;
  if (!employerSide && a.student_id !== uid) return [];
  const other = employerSide ? a.student_id : a.employer_id;
  const [named, profile] = await db.getAll(
    db.collection(employerSide ? C.students : C.employers).doc(other),
    db.collection(C.profiles).doc(other),
  );
  if (!named.exists) return [];
  return [{ name: employerSide ? named.get('full_name') : named.get('name'), phone: profile.get('phone') ?? null }];
}


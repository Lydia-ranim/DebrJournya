// profiles / student_profiles / employer_profiles (A6, B1–B3, C1, D2).
import { C, clean, db, FieldValue, invalid, rule, type Row } from '../lib/db';
import * as v from '../lib/validate';

const profileRef = (uid: string) => db.collection(C.profiles).doc(uid);

/** The caller's profiles row, made on first use (former handle_new_user). */
export async function ensureProfile(uid: string): Promise<Row> {
  const ref = profileRef(uid);
  const snap = await ref.get();
  if (snap.exists) return snap.data() as Row;
  const row = { phone: null, role: null, locale: null, created_at: FieldValue.serverTimestamp(), updated_at: FieldValue.serverTimestamp() };
  await ref.create(row).catch(async (e: { code?: number }) => {
    if (e.code !== 6) throw e; // ALREADY_EXISTS: made meanwhile
  });
  return { phone: null, role: null, locale: null };
}

export async function myRole(uid: string): Promise<string | null> {
  return ((await profileRef(uid).get()).data()?.role as string | undefined) ?? null;
}

export async function myProfile(uid: string): Promise<Row> {
  const p = await ensureProfile(uid);
  return { role: p.role ?? null, phone: p.phone ?? null, locale: p.locale ?? null };
}

/** A6: the role is chosen once (v1). */
export async function setRole(uid: string, data: Row): Promise<null> {
  const role = data.role;
  if (role !== 'student' && role !== 'employer') throw invalid('invalid role');
  await ensureProfile(uid);
  await db.runTransaction(async (tx) => {
    const ref = profileRef(uid);
    const cur = (await tx.get(ref)).data() ?? {};
    if (cur.role != null && cur.role !== role) throw rule('role already chosen');
    if (cur.role == null) tx.update(ref, { role, updated_at: FieldValue.serverTimestamp() });
  });
  return null;
}

export async function setLocale(uid: string, data: Row): Promise<null> {
  if (data.locale !== 'fr' && data.locale !== 'ar') throw invalid('profiles_locale_check');
  await ensureProfile(uid);
  await profileRef(uid).update({ locale: data.locale, updated_at: FieldValue.serverTimestamp() });
  return null;
}

async function withPhone(collection: string, uid: string): Promise<Row | null> {
  const [doc, prof] = await db.getAll(db.collection(collection).doc(uid), profileRef(uid));
  if (!doc.exists) return null;
  const row = clean({ id: uid, ...(doc.data() as Row), phone: prof.data()?.phone ?? null });
  delete row.created_at;
  delete row.updated_at;
  return row;
}

export const myStudentProfile = (uid: string) => withPhone(C.students, uid);
export const myEmployerProfile = (uid: string) => withPhone(C.employers, uid);

/** Saves the profile and the phone (B1–B3, « Mes disponibilités », D2). */
export async function saveStudentProfile(uid: string, data: Row): Promise<null> {
  const fields = v.studentProfile((data.profile ?? {}) as Row);
  const phone = v.phone(data.phone);
  await ensureProfile(uid);
  await db.runTransaction(async (tx) => {
    const ref = db.collection(C.students).doc(uid);
    const [prof, cur] = await Promise.all([tx.get(profileRef(uid)), tx.get(ref)]);
    if (!cur.exists && prof.data()?.role !== 'student') throw rule('student_profile_needs_student_role');
    tx.update(profileRef(uid), { phone, updated_at: FieldValue.serverTimestamp() });
    if (cur.exists) {
      tx.update(ref, { ...fields, updated_at: FieldValue.serverTimestamp() });
    } else {
      tx.create(ref, { ...fields, cv_file_name: null, created_at: FieldValue.serverTimestamp(), updated_at: FieldValue.serverTimestamp() });
    }
  });
  return null;
}

/** C1. `verified` is set by the team in the console, never here. */
export async function saveEmployerProfile(uid: string, data: Row): Promise<null> {
  const fields = v.employerProfile((data.profile ?? {}) as Row);
  const phone = v.phone(data.phone);
  await ensureProfile(uid);
  await db.runTransaction(async (tx) => {
    const ref = db.collection(C.employers).doc(uid);
    const [prof, cur] = await Promise.all([tx.get(profileRef(uid)), tx.get(ref)]);
    if (!cur.exists && prof.data()?.role !== 'employer') throw rule('employer_profile_needs_employer_role');
    tx.update(profileRef(uid), { phone, updated_at: FieldValue.serverTimestamp() });
    if (cur.exists) {
      tx.update(ref, { ...fields, updated_at: FieldValue.serverTimestamp() });
    } else {
      tx.create(ref, { ...fields, verified: false, created_at: FieldValue.serverTimestamp(), updated_at: FieldValue.serverTimestamp() });
    }
  });
  return null;
}

// « CV importé »: the student's own PDF, in Storage at cvs/<student id>/cv.pdf
// (5 MB max). Read by the student, or by an employer who received an
// application with it joined (former cvs_* storage policies).
import { getStorage } from 'firebase-admin/storage';
import { C, db, denied, FieldValue, invalid, rule, type Row } from '../lib/db';
import { myRole } from './profile';

export const MAX_BYTES = 5 * 1024 * 1024;

const file = (studentId: string) => getStorage().bucket().file(`cvs/${studentId}/cv.pdf`);

export const isPdf = (b: Buffer) => b.length >= 5 && b.subarray(0, 5).toString('latin1') === '%PDF-';

export async function myCvFileName(uid: string): Promise<string | null> {
  return ((await db.collection(C.students).doc(uid).get()).get('cv_file_name') as string | undefined) ?? null;
}

export async function uploadCvFile(uid: string, data: Row): Promise<null> {
  if (typeof data.bytes !== 'string') throw invalid('cv_file_check');
  const bytes = Buffer.from(data.bytes, 'base64');
  if (bytes.length > MAX_BYTES) throw invalid('cv_file_too_big');
  if (!isPdf(bytes)) throw invalid('cv_file_not_pdf');
  if ((await myRole(uid)) !== 'student') throw denied();
  const ref = db.collection(C.students).doc(uid);
  if (!(await ref.get()).exists) throw rule('profile_incomplete');
  const raw = typeof data.name === 'string' ? data.name.trim() : '';
  const name = raw === '' ? 'cv.pdf' : [...raw].slice(0, 120).join('');
  await file(uid).save(bytes, { contentType: 'application/pdf', resumable: false });
  await ref.update({ cv_file_name: name, updated_at: FieldValue.serverTimestamp() });
  return null;
}

export async function removeCvFile(uid: string): Promise<null> {
  const ref = db.collection(C.students).doc(uid);
  if ((await ref.get()).exists) await ref.update({ cv_file_name: null, updated_at: FieldValue.serverTimestamp() });
  await file(uid).delete({ ignoreNotFound: true });
  return null;
}

/** May [uid] read [studentId]'s file? */
export async function mayReadCv(uid: string, studentId: string): Promise<boolean> {
  if (uid === studentId) return true;
  const joined = await db
    .collection(C.applications)
    .where('student_id', '==', studentId)
    .where('employer_id', '==', uid)
    .where('cv_file', '==', true)
    .limit(1)
    .get();
  return !joined.empty;
}

/** The file as base64, or null (none, or not allowed). */
export async function downloadCvFile(uid: string, data: Row): Promise<string | null> {
  const studentId = String(data.student_id ?? '');
  if (!studentId || !(await mayReadCv(uid, studentId))) return null;
  try {
    const [bytes] = await file(studentId).download();
    return bytes.toString('base64');
  } catch (e) {
    if ((e as { code?: number }).code === 404) return null;
    throw e;
  }
}

// D2 « Supprimer le compte » (Law 18-07): removes the user and everything
// attached, as the former cascades did. An accepted student's place is free
// again; an employer's posts go with their applications and invitations.
import { getAuth } from 'firebase-admin/auth';
import { getStorage } from 'firebase-admin/storage';
import { C, db, FieldValue, type Row } from '../lib/db';

async function deleteWhere(collection: string, field: string, value: string): Promise<void> {
  const writer = db.bulkWriter();
  const snap = await db.collection(collection).where(field, '==', value).select().get();
  for (const d of snap.docs) writer.delete(d.ref);
  await writer.close();
}

/** Applications of one student or one post, with what hangs on them. */
async function deleteApplications(field: 'student_id' | 'post_id', value: string): Promise<void> {
  const apps = await db.collection(C.applications).where(field, '==', value).get();
  for (const a of apps.docs) {
    if (field === 'student_id' && a.get('status') === 'accepted') {
      // The place is free again; a full post opens again.
      const postRef = db.collection(C.posts).doc(a.get('post_id'));
      await db.runTransaction(async (tx) => {
        const p = await tx.get(postRef);
        if (!p.exists) return;
        tx.update(postRef, {
          accepted_count: Math.max(((p.get('accepted_count') as number) ?? 0) - 1, 0),
          status: p.get('status') === 'filled' ? 'open' : p.get('status'),
          updated_at: FieldValue.serverTimestamp(),
        });
      });
    }
    await deleteWhere(C.notifications, 'application_id', a.id);
    await a.ref.delete();
  }
}

export async function deleteUserData(uid: string): Promise<void> {
  // As a student.
  await deleteApplications('student_id', uid);
  await deleteWhere(C.invitations, 'student_id', uid);
  await getStorage().bucket().file(`cvs/${uid}/cv.pdf`).delete({ ignoreNotFound: true }).catch(() => undefined);
  await db.collection(C.students).doc(uid).delete();
  // As an employer.
  const posts = await db.collection(C.posts).where('employer_id', '==', uid).select().get();
  for (const p of posts.docs) {
    await deleteApplications('post_id', p.id);
    await deleteWhere(C.invitations, 'post_id', p.id);
    await deleteWhere(C.notifications, 'post_id', p.id);
    await p.ref.delete();
  }
  await db.collection(C.employers).doc(uid).delete();
  // Either.
  await deleteWhere(C.notifications, 'user_id', uid);
  await deleteWhere(C.deviceTokens, 'user_id', uid);
  await deleteWhere(C.support, 'user_id', uid);
  await db.collection(C.profiles).doc(uid).delete();
}

export async function deleteMyAccount(uid: string, _data?: Row): Promise<null> {
  await deleteUserData(uid);
  await getAuth().deleteUser(uid).catch((e: { code?: string }) => {
    if (e.code !== 'auth/user-not-found') throw e;
  });
  return null;
}

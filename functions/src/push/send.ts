// Sends a new notifications document to the user's phones (FCM), in each
// phone's language. Tokens FCM says are gone are removed. A push failing
// never undoes the application: the document is already written.
import { getMessaging } from 'firebase-admin/messaging';
import { logger } from 'firebase-functions/v2';
import { C, db, type Row } from '../lib/db';
import { fcmMessage, localeOf, type Notification } from './messages';

const DEAD = new Set(['messaging/registration-token-not-registered', 'messaging/invalid-registration-token']);

export async function sendNotification(id: string, n: Row): Promise<{ sent: number; removed: number; failed: number }> {
  const tokens = await db.collection(C.deviceTokens).where('user_id', '==', n.user_id).get();
  if (tokens.empty) return { sent: 0, removed: 0, failed: 0 };
  const note = { ...(n as unknown as Notification), id };
  const messages = tokens.docs.map((t) => fcmMessage(note, localeOf(t.get('locale')), t.id));
  const res = await getMessaging().sendEach(messages);
  const dead: string[] = [];
  res.responses.forEach((r, i) => {
    if (!r.success && r.error && DEAD.has(r.error.code)) dead.push(tokens.docs[i].id);
    else if (!r.success) logger.warn('push failed', { code: r.error?.code });
  });
  if (dead.length) {
    const batch = db.batch();
    for (const t of dead) batch.delete(db.collection(C.deviceTokens).doc(t));
    await batch.commit();
  }
  return { sent: res.successCount, removed: dead.length, failed: res.failureCount - dead.length };
}

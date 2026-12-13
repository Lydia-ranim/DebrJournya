// D5 « Nous écrire »: messages to the team (read in the Firebase console,
// collection support_messages). 5 a day.
import { C, db, FieldValue, invalid, rule, Timestamp, type Row } from '../lib/db';

const SUBJECTS = ['application', 'post', 'account', 'bug', 'other'];

export async function sendSupport(uid: string, data: Row): Promise<null> {
  if (typeof data.subject !== 'string' || !SUBJECTS.includes(data.subject)) throw invalid('support_messages_subject_check');
  const message = typeof data.message === 'string' ? data.message.trim() : '';
  const n = [...message].length;
  if (n < 10 || n > 2000) throw invalid('support_messages_message_check');
  const since = Timestamp.fromMillis(Date.now() - 86400000);
  await db.runTransaction(async (tx) => {
    const recent = await tx.get(
      db.collection(C.support).where('user_id', '==', uid).where('created_at', '>', since),
    );
    if (recent.size >= 5) throw rule('too_many_messages');
    tx.create(db.collection(C.support).doc(), {
      user_id: uid,
      subject: data.subject,
      message,
      created_at: FieldValue.serverTimestamp(),
    });
  });
  return null;
}

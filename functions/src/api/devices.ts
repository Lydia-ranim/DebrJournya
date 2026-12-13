// Where pushes go: one FCM token per phone, tied to the signed-in account
// (device_tokens, document id = the token). A token held by another account
// (same phone, new account) moves to the caller. 5 phones per account.
import { C, db, FieldValue, invalid, type Row } from '../lib/db';

export async function registerDeviceToken(uid: string, data: Row): Promise<null> {
  const token = data.p_token;
  if (typeof token !== 'string' || token.length < 20 || token.length > 4096 || token.includes('/')) {
    throw invalid('device_tokens_token_check');
  }
  if (data.p_platform !== 'android' && data.p_platform !== 'ios') throw invalid('device_tokens_platform_check');
  const locale = data.p_locale ?? 'fr';
  if (locale !== 'fr' && locale !== 'ar') throw invalid('device_tokens_locale_check');
  await db.collection(C.deviceTokens).doc(token).set({
    user_id: uid,
    platform: data.p_platform,
    locale,
    updated_at: FieldValue.serverTimestamp(),
  });
  const mine = await db.collection(C.deviceTokens).where('user_id', '==', uid).orderBy('updated_at', 'desc').get();
  const extra = mine.docs.slice(5);
  if (extra.length) {
    const batch = db.batch();
    for (const d of extra) batch.delete(d.ref);
    await batch.commit();
  }
  return null;
}

/** Sign-out: forgets the token, only if it is the caller's. */
export async function unregisterDeviceToken(uid: string, data: Row): Promise<null> {
  if (typeof data.p_token !== 'string' || data.p_token === '' || data.p_token.includes('/')) return null;
  const ref = db.collection(C.deviceTokens).doc(data.p_token);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (snap.exists && snap.get('user_id') === uid) tx.delete(ref);
  });
  return null;
}

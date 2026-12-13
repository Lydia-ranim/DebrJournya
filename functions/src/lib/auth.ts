// Who is calling. Every callable needs a signed-in user whose e-mail is
// confirmed (the link e-mailed at sign-up): the server-side half of A5.
import { HttpsError, type CallableRequest } from 'firebase-functions/v2/https';

export function uidOf(req: Pick<CallableRequest, 'auth'>): string {
  const auth = req.auth;
  if (!auth) throw new HttpsError('unauthenticated', 'not_signed_in');
  if (auth.token.email_verified !== true && auth.token.firebase?.sign_in_provider !== 'google.com') {
    throw new HttpsError('permission-denied', 'email_not_confirmed');
  }
  return auth.uid;
}

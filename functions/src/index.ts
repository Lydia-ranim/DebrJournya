// DebrJournya server on Firebase. The app calls these functions (never
// Firestore directly): each one checks the caller and the business rules of
// CLAUDE.md §3, then reads or writes Firestore with the Admin SDK.
import { setGlobalOptions } from 'firebase-functions/v2';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';
import { logger } from 'firebase-functions/v2';
import { uidOf } from './lib/auth';
import type { Row } from './lib/db';
import * as account from './api/account';
import * as applications from './api/applications';
import * as cv from './api/cv';
import * as devices from './api/devices';
import * as posts from './api/posts';
import * as profile from './api/profile';
import * as suggestions from './api/suggestions';
import * as support from './api/support';
import { sendNotification } from './push/send';

export const REGION = 'europe-west1';
setGlobalOptions({ region: REGION, maxInstances: 10 });

type Handler = (uid: string, data: Row) => Promise<unknown>;

/** A callable for a signed-in user with a confirmed e-mail. Unexpected
 *  errors are logged and answered as « internal » (no details leak). */
function api(handler: Handler, opts: { memory?: '256MiB' | '512MiB' } = {}) {
  return onCall({ memory: opts.memory ?? '256MiB' }, async (req: CallableRequest<unknown>) => {
    const uid = uidOf(req);
    const data = (req.data && typeof req.data === 'object' ? req.data : {}) as Row;
    try {
      return (await handler(uid, data)) ?? null;
    } catch (e) {
      if (e instanceof HttpsError) throw e;
      logger.error('api error', e);
      throw new HttpsError('internal', 'server_error');
    }
  });
}

// Profiles (A6, B1–B3, C1, D2)
export const myProfile = api((uid) => profile.myProfile(uid));
export const setRole = api(profile.setRole);
export const setLocale = api(profile.setLocale);
export const myStudentProfile = api((uid) => profile.myStudentProfile(uid));
export const saveStudentProfile = api(profile.saveStudentProfile);
export const myEmployerProfile = api((uid) => profile.myEmployerProfile(uid));
export const saveEmployerProfile = api(profile.saveEmployerProfile);

// Posts (B4, B7, C3–C5)
export const feed = api((uid, data) => posts.feed(uid, data));
export const employerPosts = api((uid) => posts.employerPosts(uid));
export const createPost = api(posts.createPost);
export const updatePost = api(posts.updatePost);
export const closePost = api(posts.closePost);
export const availableStudents = api(posts.availableStudents);

// Applications (B9, B10, C6, C7, D3)
export const apply = api(applications.apply);
export const myApplications = api((uid) => applications.myApplications(uid));
export const postApplicants = api(applications.postApplicants);
export const markViewed = api(applications.markViewed);
export const decide = api(applications.decide);
export const applicationContact = api(applications.applicationContact);

// C8 and invitations
export const postSuggestions = api(suggestions.postSuggestions);
export const invite = api(suggestions.invite);
export const myInvitations = api((uid) => suggestions.myInvitations(uid));

// « CV importé » (5 MB files go through as base64)
export const myCvFileName = api((uid) => cv.myCvFileName(uid));
export const uploadCvFile = api(cv.uploadCvFile, { memory: '512MiB' });
export const removeCvFile = api((uid) => cv.removeCvFile(uid));
export const downloadCvFile = api(cv.downloadCvFile, { memory: '512MiB' });

// D5, push tokens, D2 account deletion
export const sendSupport = api(support.sendSupport);
export const registerDeviceToken = api(devices.registerDeviceToken);
export const unregisterDeviceToken = api(devices.unregisterDeviceToken);
export const deleteMyAccount = api(account.deleteMyAccount);

// Push: each new notifications document goes to the user's phones.
export const sendPush = onDocumentCreated('notifications/{id}', async (event) => {
  const n = event.data?.data();
  if (!n) return;
  try {
    const r = await sendNotification(event.params.id, n);
    logger.info('push', r);
  } catch (e) {
    logger.error('push error', e);
  }
});

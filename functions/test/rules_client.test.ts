// The app never touches Firestore or Storage directly: the security rules
// refuse every client read and write, signed in or not (the former RLS and
// column grants). Everything goes through the functions.
import './setup';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { after, before, test } from 'node:test';
import {
  assertFails,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';

let env: RulesTestEnvironment;
const root = join(__dirname, '../../..');

before(async () => {
  const [fsHost, fsPort] = process.env.FIRESTORE_EMULATOR_HOST!.split(':');
  const [stHost, stPort] = (process.env.FIREBASE_STORAGE_EMULATOR_HOST ?? '127.0.0.1:9199').split(':');
  env = await initializeTestEnvironment({
    projectId: process.env.GCLOUD_PROJECT,
    firestore: { host: fsHost, port: Number(fsPort), rules: readFileSync(join(root, 'firestore.rules'), 'utf8') },
    storage: { host: stHost, port: Number(stPort), rules: readFileSync(join(root, 'storage.rules'), 'utf8') },
  });
});

after(async () => {
  await env.cleanup();
});

for (const collection of ['profiles', 'student_profiles', 'employer_profiles', 'posts', 'applications', 'invitations', 'notifications', 'device_tokens', 'support_messages']) {
  test(`${collection}: no client read or write, even one's own`, async () => {
    const me = env.authenticatedContext('u1', { email_verified: true }).firestore();
    const anon = env.unauthenticatedContext().firestore();
    await assertFails(me.collection(collection).doc('u1').get());
    await assertFails(me.collection(collection).doc('u1').set({ user_id: 'u1', role: 'employer' }));
    await assertFails(me.collection(collection).where('user_id', '==', 'u1').get());
    await assertFails(anon.collection(collection).doc('u1').get());
  });
}

test('cvs bucket: no client read or write, even in one\'s own folder', async () => {
  const me = env.authenticatedContext('u1', { email_verified: true }).storage();
  await assertFails(me.ref('cvs/u1/cv.pdf').put(new Uint8Array([0x25, 0x50, 0x44, 0x46, 0x2d])).then());
  await assertFails(me.ref('cvs/u1/cv.pdf').getDownloadURL());
});

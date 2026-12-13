// Removes the seeded accounts and everything attached to them (posts,
// applications, invitations, notifications, profiles), as account deletion
// does: the former `delete from auth.users where raw_user_meta_data ->> 'demo'`.
//
//   npm run cleanup -- --demo|--qa [--live]
//
// Run it before the public launch (both kinds). Accounts are found by their
// custom claim ({demo: true} or {qa: true}, set by the seed), never by name.
// --live needs Application Default Credentials, as for the seed.
const live = process.argv.includes('--live');
if (live) {
  process.env.GCLOUD_PROJECT = 'debrjournya-586af';
} else {
  process.env.GCLOUD_PROJECT ??= 'demo-debrjournya';
  process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
  process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';
  process.env.FIREBASE_STORAGE_EMULATOR_HOST ??= '127.0.0.1:9199';
}
process.env.FIREBASE_CONFIG ??= JSON.stringify({
  projectId: process.env.GCLOUD_PROJECT,
  storageBucket: `${process.env.GCLOUD_PROJECT}.firebasestorage.app`,
});

const { getAuth } = require('firebase-admin/auth') as typeof import('firebase-admin/auth');
const account = require('../src/api/account') as typeof import('../src/api/account');

async function main(): Promise<void> {
  const kinds = (['demo', 'qa'] as const).filter((k) => process.argv.includes(`--${k}`));
  if (kinds.length === 0) throw new Error('Say what to remove: --demo, --qa or both.');
  const auth = getAuth();
  const found: string[] = [];
  let page: string | undefined;
  do {
    const res = await auth.listUsers(1000, page);
    for (const u of res.users) {
      if (kinds.some((k) => u.customClaims?.[k] === true)) found.push(u.uid);
    }
    page = res.pageToken;
  } while (page);
  console.log(`Removing ${found.length} ${kinds.join(' + ')} accounts on ${live ? 'the LIVE project' : 'the emulators'}.`);
  for (const uid of found) await account.deleteMyAccount(uid);
  console.log('Done.');
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});

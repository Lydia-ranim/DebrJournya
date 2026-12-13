// Seeds Firestore + Auth (former supabase/seed/*.sql): the wilayas and
// communes, the demo employers / posts / students (they cannot sign in), and
// the QA accounts for teammates (one shared password, never in the repo).
//
//   npm run seed -- [--demo] [--qa]            on the emulators (npm run serve)
//   npm run seed -- --live [--demo] [--qa]     on debrjournya-586af
//
// With neither --demo nor --qa it seeds both. The QA accounts need
// QA_PASSWORD in the environment (`read -s QA_PASSWORD; export QA_PASSWORD`):
// never on the command line, never in a file. --live needs Application
// Default Credentials (`gcloud auth application-default login`) for an
// account that owns the project.
//
// Safe to run again: fixed ids, what exists is kept. Applications and
// decisions go through the same functions the app calls, so the match and
// the counters are computed as in real use. Remove everything with
// `npm run cleanup`.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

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

// After the environment: these read it when loaded.
const { getAuth } = require('firebase-admin/auth') as typeof import('firebase-admin/auth');
const { C, db, FieldValue } = require('../src/lib/db') as typeof import('../src/lib/db');
const v = require('../src/lib/validate') as typeof import('../src/lib/validate');
const { addDays, today } = require('../src/lib/time') as typeof import('../src/lib/time');
const apps = require('../src/api/applications') as typeof import('../src/api/applications');
const { seed } = require('./seed_data') as typeof import('./seed_data');
type Kind = import('./seed_data').Kind;

const now = FieldValue.serverTimestamp;

/** Creates the doc unless it exists; true when created. */
async function createOnce(collection: string, id: string, data: Record<string, unknown>): Promise<boolean> {
  try {
    await db.collection(collection).doc(id).create(data);
    return true;
  } catch (e) {
    if ((e as { code?: number }).code === 6) return false; // ALREADY_EXISTS
    throw e;
  }
}

async function geo(): Promise<void> {
  const file = join(__dirname, '../../data/communes.json');
  const { wilayas, communes } = JSON.parse(readFileSync(file, 'utf8')) as {
    wilayas: Array<[number, string, string, number, number]>;
    communes: Array<[number, number, string, string, number, number]>;
  };
  const writer = db.bulkWriter();
  for (const [code, name_fr, name_ar, lat, lng] of wilayas) {
    writer.set(db.collection(C.wilayas).doc(String(code)), { code, name_fr, name_ar, lat, lng });
  }
  // Names stay in the app (assets/data/communes.json), as in the former table.
  for (const [id, wilaya_code, , , lat, lng] of communes) {
    writer.set(db.collection(C.communes).doc(String(id)), { id, wilaya_code, lat, lng });
  }
  await writer.close();
  console.log(`geo: ${wilayas.length} wilayas, ${communes.length} communes`);
}

async function accounts(kind: Kind, password: string | undefined): Promise<void> {
  const auth = getAuth();
  for (const a of seed[kind].accounts) {
    try {
      await auth.getUser(a.id);
    } catch {
      await auth.createUser({
        uid: a.id,
        email: a.email,
        emailVerified: true,
        // Demo accounts have no password and stay disabled: nobody signs in
        // as them, so nobody accepts on their posts or reads their phone.
        ...(kind === 'qa' ? { password } : { disabled: true }),
      });
    }
    await auth.setCustomUserClaims(a.id, { [kind]: true });
    await createOnce(C.profiles, a.id, {
      role: a.role, phone: a.phone, locale: 'fr', [kind]: true, created_at: now(), updated_at: now(),
    });
  }
}

async function profiles(kind: Kind): Promise<void> {
  for (const e of seed[kind].employers) {
    const { id, verified, ...fields } = e;
    await createOnce(C.employers, id, {
      ...v.employerProfile(fields), verified, created_at: now(), updated_at: now(),
    });
  }
  for (const s of seed[kind].students) {
    const { id, ...fields } = s;
    await createOnce(C.students, id, {
      ...v.studentProfile({ ...fields, onboarded: true, visible_to_employers: true }),
      cv_file_name: null, created_at: now(), updated_at: now(),
    });
  }
}

async function posts(kind: Kind): Promise<void> {
  const day = today();
  let made = 0;
  for (const p of seed[kind].posts) {
    const { id, employer_id, once, ...rest } = p;
    const fields = v.postFields({
      ...rest,
      schedule: once ? 'once' : 'recurring',
      date_start: once ? addDays(day, once[0]) : null,
      date_end: once && once[1] != null ? addDays(day, once[1]) : null,
    });
    const created = await createOnce(C.posts, id, {
      ...fields, employer_id, status: 'open', accepted_count: 0, created_at: now(), updated_at: now(),
    });
    if (created) made++;
  }
  console.log(`${kind}: ${made} new posts (${seed[kind].posts.length} in all)`);
}

/** Applications made as the student, decisions as the employer (viewed first, as the app does). */
async function applications(kind: Kind): Promise<void> {
  for (const a of seed[kind].applications) {
    try {
      await apps.apply(a.student_id, { post_id: a.post_id, message: a.message, cv_language: a.cv_language });
    } catch (e) {
      if ((e as Error).message !== 'applications_once') throw e;
      continue; // seeded before: its decision too
    }
    if (!a.then) continue;
    const id = apps.applicationId(a.post_id, a.student_id);
    const employer = seed[kind].posts.find((p) => p.id === a.post_id)!.employer_id;
    await apps.markViewed(employer, { id });
    if (a.then !== 'viewed') await apps.decide(employer, { id, accept: a.then === 'accepted' });
  }
  for (const i of seed[kind].invitations) {
    await createOnce(C.invitations, apps.applicationId(i.post_id, i.student_id), { ...i, created_at: now() });
  }
}

async function main(): Promise<void> {
  const only = (['demo', 'qa'] as const).filter((k) => process.argv.includes(`--${k}`));
  const kinds: Kind[] = only.length ? [...only] : ['demo', 'qa'];
  const password = process.env.QA_PASSWORD;
  if (kinds.includes('qa') && (!password || password.length < 8)) {
    throw new Error('Set QA_PASSWORD (8+ characters) in the environment to seed the QA accounts.');
  }
  console.log(`Seeding ${kinds.join(' + ')} on ${live ? 'the LIVE project' : 'the emulators'} (${process.env.GCLOUD_PROJECT}).`);
  await geo();
  for (const kind of kinds) {
    await accounts(kind, password);
    await profiles(kind);
    await posts(kind);
    await applications(kind);
  }
  console.log('Done.');
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});

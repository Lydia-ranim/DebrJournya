// Business rules on the emulators (CLAUDE.md §3): the former
// supabase/tests/rules.sql, case by case (same numbers). Cases that only
// tested Postgres privileges (RLS, column grants) are covered by the security
// rules denying every client access (rules_client.test.ts) and by the
// functions being the only way in.
import './setup';
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { getAuth } from 'firebase-admin/auth';
import { HttpsError } from 'firebase-functions/v2/https';
import { C, db } from '../src/lib/db';
import { addDays, today } from '../src/lib/time';
import * as account from '../src/api/account';
import * as apps from '../src/api/applications';
import * as cv from '../src/api/cv';
import * as devices from '../src/api/devices';
import * as posts from '../src/api/posts';
import * as profile from '../src/api/profile';
import * as sugg from '../src/api/suggestions';
import * as support from '../src/api/support';

const run = Math.random().toString(36).slice(2, 8);
const U = {
  stu1: `stu1-${run}`, stu2: `stu2-${run}`, stu3: `stu3-${run}`,
  emp1: `emp1-${run}`, emp2: `emp2-${run}`, emp3: `emp3-${run}`, out: `out-${run}`,
};

async function fails(p: Promise<unknown>, name: RegExp | string): Promise<void> {
  await assert.rejects(p, (e: unknown) => {
    assert.ok(e instanceof HttpsError, `not an HttpsError: ${e}`);
    if (typeof name === 'string') assert.equal(e.message, name);
    else assert.match(e.message, name);
    return true;
  });
}

const d = (n: number) => addDays(today(), n);

/** A post as the app sends it (PostDraft.toRow). */
function draft(o: Record<string, unknown>) {
  return {
    kind: 'mission', category: 'service', paid: true, pay_amount: 1000, pay_unit: 'day',
    schedule: 'recurring', date_start: null, date_end: null, days: 96,
    start_time: '08:00', end_time: '14:00', commune_id: 558, address: '12 rue Didouche',
    places: 1, skills: [], languages: [], description: 'Une annonce de test.', ...o,
  };
}

const ids: Record<string, string> = {};
const create = async (who: string, title: string, o: Record<string, unknown> = {}) => {
  const { id } = await posts.createPost(who, { post: draft({ title, ...o }) });
  ids[title] = id;
  return id;
};
const feedTitles = async (who: string, q: Record<string, unknown> = {}) =>
  (await posts.feed(who, q)).map((r) => r.title as string);
const appId = (title: string, who: string) => apps.applicationId(ids[title], who);
const postOf = async (title: string) => (await db.collection(C.posts).doc(ids[title]).get()).data()!;

before(async () => {
  for (const uid of Object.values(U)) {
    await getAuth().createUser({ uid, email: `${uid}@rules.test`, emailVerified: true }).catch(() => undefined);
  }
  const set = (uid: string, role: string | null, phone: string | null) =>
    db.collection(C.profiles).doc(uid).set({ role, phone, locale: 'fr' });
  await set(U.stu1, 'student', '+213661000001');
  await set(U.stu2, 'student', '+213661000002');
  await set(U.stu3, 'student', '+213661000003');
  await set(U.emp1, 'employer', '+213770000001');
  await set(U.emp2, 'employer', '+213770000002');
  await set(U.emp3, 'employer', '+213770000003');
  await set(U.out, null, null);
  const student = (full_name: string, field_of_study: string, study_year: string, availability: number) => ({
    full_name, university: 'USTHB', field_of_study, study_year, commune_id: 558, languages: [], bio: '',
    skills: [], work_types: [], availability, onboarded: true, visible_to_employers: true, cv_file_name: null,
  });
  // stu2: Bab Ezzouar, every morning free, no skills. stu3: Bab Ezzouar, no slot.
  await db.collection(C.students).doc(U.stu2).set(student('Karim Test', 'Maths', 'l2', 17895697));
  await db.collection(C.students).doc(U.stu3).set(student('Lina Test', 'Chimie', 'm1', 0));
  await db.collection(C.employers).doc(U.emp2).set({
    name: 'Association Test', activity: 'association', commune_id: 556, address: '3 rue Larbi Ben Mhidi',
    description: '', verified: true,
  });
  // emp3: Annaba, ~400 km from the Algiers students (cases 140+).
  await db.collection(C.employers).doc(U.emp3).set({
    name: 'Plonge Test', activity: 'food', commune_id: 842, address: '1 cours de la Révolution',
    description: '', verified: false,
  });
});

after(async () => {
  for (const uid of Object.values(U)) await account.deleteMyAccount(uid).catch(() => undefined);
});

// ── Student profile ─────────────────────────────────────────────────────
const amina = {
  full_name: 'Amina Test', university: 'Université Alger 1', field_of_study: 'Informatique',
  study_year: 'l3', commune_id: 556, languages: ['fr', 'ar'], bio: '', skills: ['service'],
  work_types: [], availability: 17825792, onboarded: true, visible_to_employers: true,
};
const saveAmina = (o: Record<string, unknown>) =>
  profile.saveStudentProfile(U.stu1, { profile: { ...amina, ...o }, phone: '+213661000001' });

test('1 student creates own profile', async () => {
  await saveAmina({});
  assert.equal((await profile.myStudentProfile(U.stu1))!.full_name, 'Amina Test');
});
test('2 employer cannot create a student profile', async () => {
  await fails(profile.saveStudentProfile(U.emp1, { profile: amina, phone: null }), 'student_profile_needs_student_role');
});
test('3–7 contact details in the bio refused', async () => {
  for (const bio of ['Appelle-moi au 0661 23 45 67', 'Écris à amina@mail.com', 'Mon site www.amina.dz', 'insta: @amina_dz', 'رقمي ٠٦٦١٢٣٤٥٦٧']) {
    await fails(saveAmina({ bio }), 'safe_text_no_contact');
  }
});
test('8 ordinary bio accepted', async () => {
  await saveAmina({ bio: "Master 1, 2 ans d'expérience, dispo 8h-14h, 1 500 DA" });
});
test('9 bio over 160 characters refused', async () => {
  await fails(saveAmina({ bio: 'a'.repeat(161) }), /check/);
});
test('10 11 skills refused', async () => {
  await fails(saveAmina({ skills: 'abcdefghijk'.split('') }), /check/);
});
test('11–12 a student only reaches their own profile', async () => {
  assert.equal((await profile.myStudentProfile(U.stu1))!.id, U.stu1);
});
test('13 student cannot change own role', async () => {
  await fails(profile.setRole(U.stu1, { role: 'employer' }), 'role already chosen');
});
test('14 phone format checked', async () => {
  await fails(profile.saveStudentProfile(U.stu1, { profile: amina, phone: '+213461000001' }), 'profiles_phone_format');
});

// ── Employer profile and posts ──────────────────────────────────────────
test('20 employer creates own profile', async () => {
  await profile.saveEmployerProfile(U.emp1, {
    profile: { name: 'Café Test', activity: 'food', commune_id: 558, address: '12 rue Didouche', description: '' },
    phone: '+213770000001',
  });
  assert.equal((await profile.myEmployerProfile(U.emp1))!.verified, false);
});
test('21 student cannot create an employer profile', async () => {
  await fails(profile.saveEmployerProfile(U.stu1, {
    profile: { name: 'Faux', activity: 'food', commune_id: 558, address: '12 rue X' }, phone: null,
  }), 'employer_profile_needs_employer_role');
});
test('22 employer cannot verify itself', async () => {
  await profile.saveEmployerProfile(U.emp1, {
    profile: { name: 'Café Test', activity: 'food', commune_id: 558, address: '12 rue Didouche', verified: true },
    phone: '+213770000001',
  });
  assert.equal((await profile.myEmployerProfile(U.emp1))!.verified, false);
});
test('23 paid post needs an amount', async () => {
  await fails(create(U.emp1, 'Sans montant', { pay_amount: null }), 'posts_pay');
});
test('24 unpaid job refused (events only)', async () => {
  await fails(create(U.emp2, 'Job gratuit', { kind: 'job', paid: false, pay_amount: null, pay_unit: null }), 'posts_unpaid_events_only');
});
const unpaidEvent = { kind: 'event', category: 'events', paid: false, pay_amount: null, pay_unit: null, schedule: 'once', date_start: d(3), days: 0, start_time: '09:00', end_time: '13:00', places: 5 };
test('25 unpaid event needs a verified employer', async () => {
  await fails(create(U.emp1, 'Bénévolat', unpaidEvent), 'unpaid_needs_verification');
});
test('26 verified employer posts an unpaid event', async () => {
  await create(U.emp2, 'Accueil salon du livre', { ...unpaidEvent, commune_id: 556, address: '3 rue Larbi Ben Mhidi' });
});
test('27 phone in a post description refused', async () => {
  await fails(create(U.emp1, 'Appel', { description: 'Appelez le 0661 98 76 54 pour postuler.' }), 'safe_text_no_contact');
});
test('28 post in the past refused', async () => {
  await fails(create(U.emp1, 'Passé', { schedule: 'once', date_start: '2020-01-01', days: 0 }), 'post_in_past');
});
test('29–31 three posts', async () => {
  await create(U.emp1, 'Serveur week-end', { pay_amount: 1500, pay_unit: 'service', places: 2, skills: ['service', 'cashier'], description: 'Service en salle le week-end.' });
  assert.equal((await postOf('Serveur week-end')).status, 'open');
  await create(U.emp1, 'Caisse samedi', { category: 'sales', pay_amount: 2000, schedule: 'once', date_start: d(7), days: 0, start_time: '09:00', end_time: '17:00' });
  await create(U.emp1, 'Soirée inventaire', { kind: 'job', category: 'sales', pay_amount: 300, pay_unit: 'hour', days: 16, start_time: '22:00', end_time: '06:00', places: 3, description: 'Inventaire de nuit en magasin.' });
});
test('32 fourth open post refused', async () => {
  await fails(create(U.emp1, 'Une de trop'), 'post_limit_reached');
});
test('33 student cannot post', async () => {
  await fails(create(U.stu1, 'Faux'), 'employer_profile_missing');
});
test('34–35 status and counters are not the employer\'s to set', async () => {
  await posts.updatePost(U.emp1, { id: ids['Soirée inventaire'], post: { ...draft({ title: 'Soirée inventaire', kind: 'job', category: 'sales', pay_amount: 300, pay_unit: 'hour', days: 16, start_time: '22:00', end_time: '06:00', places: 3, description: 'Inventaire de nuit en magasin.' }), status: 'filled', accepted_count: 2 } });
  const p = await postOf('Soirée inventaire');
  assert.equal(p.status, 'open');
  assert.equal(p.accepted_count, 0);
});

// ── F4 Modifier une annonce ─────────────────────────────────────────────
const inventaire = (o: Record<string, unknown> = {}) => draft({ title: 'Soirée inventaire', kind: 'job', category: 'sales', pay_amount: 300, pay_unit: 'hour', days: 16, start_time: '22:00', end_time: '06:00', places: 4, description: 'Inventaire de nuit, magasin du centre.', ...o });
test('35.1 edit the text and places of an open post', async () => {
  await posts.updatePost(U.emp1, { id: ids['Soirée inventaire'], post: inventaire() });
  const p = await postOf('Soirée inventaire');
  assert.equal(`${p.places} ${p.status}`, '4 open');
});
test('35.2 the type never changes', async () => {
  await posts.updatePost(U.emp1, { id: ids['Soirée inventaire'], post: inventaire({ kind: 'event' }) });
  assert.equal((await postOf('Soirée inventaire')).kind, 'job');
});
test('35.3 nobody else edits it', async () => {
  await fails(posts.updatePost(U.emp2, { id: ids['Soirée inventaire'], post: inventaire({ places: 9 }) }), 'post not found');
});
test('35.4 no date in the past', async () => {
  await fails(posts.updatePost(U.emp1, { id: ids['Caisse samedi'], post: draft({ title: 'Caisse samedi', category: 'sales', pay_amount: 2000, schedule: 'once', date_start: d(-3), days: 0, start_time: '09:00', end_time: '17:00' }) }), 'post_in_past');
});
test('35.5 no phone number in the new description', async () => {
  await fails(posts.updatePost(U.emp1, { id: ids['Soirée inventaire'], post: inventaire({ description: 'Appelez le 0661 23 45 67' }) }), 'safe_text_no_contact');
});
test('35.6 unpaid needs a verified employer, on edit too', async () => {
  await fails(posts.updatePost(U.emp1, { id: ids['Soirée inventaire'], post: inventaire({ kind: 'event', paid: false, pay_amount: null, pay_unit: null }) }), /unpaid_needs_verification|posts_unpaid_events_only/);
});

// ── Feed and match ──────────────────────────────────────────────────────
test('40 feed match = 0.5·dispo + 0.3·skills + 0.2·distance', async () => {
  const row = (await posts.feed(U.stu1, { p_for_you: true })).find((r) => r.title === 'Serveur week-end')!;
  const km = row.distance_km as number;
  assert.equal(row.match, Math.round(100 * (0.5 * (480 / 720) + 0.3 * 0.5 + 0.2 * Math.max(0, 1 - km / 15))));
});
test('41 feed gives the matching slots (Sat + Sun mornings)', async () => {
  assert.equal((await posts.feed(U.stu1, {})).find((r) => r.title === 'Serveur week-end')!.matching_cells, 17825792);
});
test('42–43 Pour toi hides posts outside the free slots, Tout lists them', async () => {
  assert.ok(!(await feedTitles(U.stu1, { p_for_you: true })).includes('Soirée inventaire'));
  assert.ok((await feedTitles(U.stu1, {})).includes('Soirée inventaire'));
});
test('44 kind filter', async () => {
  assert.deepEqual(await feedTitles(U.stu1, { p_kind: 'event' }), ['Accueil salon du livre']);
});
test('45 search in titles', async () => {
  assert.deepEqual(await feedTitles(U.stu1, { p_search: 'inventaire' }), ['Soirée inventaire']);
});
test('46 search by commune ids from the app', async () => {
  assert.equal((await feedTitles(U.stu1, { p_search: 'Bab Ezzouar', p_communes: [558] })).length, 3);
});
test('47 search treats % literally', async () => {
  assert.equal((await feedTitles(U.stu1, { p_search: '%' })).length, 0);
});
test('48 search ignores accents and case', async () => {
  assert.equal((await feedTitles(U.stu1, { p_search: 'cafe' })).length, 3);
  assert.equal((await feedTitles(U.stu1, { p_search: 'CAFÉ' })).length, 3);
});

// ── Applying ────────────────────────────────────────────────────────────
test('50 user without a student profile cannot apply', async () => {
  await fails(apps.apply(U.out, { post_id: ids['Serveur week-end'] }), 'profile_incomplete');
});
test('51–52 student applies; the match is stored', async () => {
  await apps.apply(U.stu1, { post_id: ids['Serveur week-end'], message: 'Disponible tout le week-end.', cv_language: 'fr' });
  const a = (await db.collection(C.applications).doc(appId('Serveur week-end', U.stu1)).get()).data()!;
  assert.equal(a.status, 'sent');
  const f = (await posts.feed(U.stu1, {})).find((r) => r.title === 'Serveur week-end')!;
  assert.equal(a.match, f.match);
});
test('53 cannot apply twice', async () => {
  await fails(apps.apply(U.stu1, { post_id: ids['Serveur week-end'] }), 'applications_once');
});
test('54 phone in the message refused', async () => {
  await fails(apps.apply(U.stu1, { post_id: ids['Caisse samedi'], message: 'Mon numéro : 0661234567' }), 'safe_text_no_contact');
});
test('54.1 a CV in another language is refused', async () => {
  await fails(apps.apply(U.stu2, { post_id: ids['Caisse samedi'], cv_language: 'en' }), 'applications_cv_language');
});
test('55 student cannot accept own application', async () => {
  await fails(apps.decide(U.stu1, { id: appId('Serveur week-end', U.stu1), accept: true }), 'application not found');
});
test('56 feed marks the post as applied', async () => {
  assert.equal((await posts.feed(U.stu1, {})).find((r) => r.title === 'Serveur week-end')!.applied, true);
});
test('57 stu2 applies to the single-date post', async () => {
  await apps.apply(U.stu2, { post_id: ids['Caisse samedi'] });
});

// ── Notifications and device tokens ─────────────────────────────────────
const notes = async (uid: string) =>
  (await db.collection(C.notifications).where('user_id', '==', uid).get()).docs.map((n) => n.data());
test('57.1 each application notifies the employer', async () => {
  const titles = (await notes(U.emp1)).filter((n) => n.kind === 'application_received').map((n) => n.post_title).sort();
  assert.deepEqual(titles, ['Caisse samedi', 'Serveur week-end']);
});
test('57.2 nothing for the student yet', async () => {
  assert.equal((await notes(U.stu1)).length, 0);
});
const tok = (c: string) => `tok-${run}-${c.repeat(30)}`;
test('57.4–57.6 the same phone, new account: the token moves', async () => {
  await devices.registerDeviceToken(U.stu1, { p_token: tok('a'), p_platform: 'android' });
  await devices.registerDeviceToken(U.stu2, { p_token: tok('a'), p_platform: 'android' });
  assert.equal((await db.collection(C.deviceTokens).doc(tok('a')).get()).get('user_id'), U.stu2);
});
test('57.9–58.3 only the owner unregisters', async () => {
  await devices.unregisterDeviceToken(U.stu1, { p_token: tok('a') });
  assert.ok((await db.collection(C.deviceTokens).doc(tok('a')).get()).exists);
  await devices.unregisterDeviceToken(U.stu2, { p_token: tok('a') });
  assert.ok(!(await db.collection(C.deviceTokens).doc(tok('a')).get()).exists);
});
test('58.4 unknown platform refused', async () => {
  await fails(devices.registerDeviceToken(U.stu1, { p_token: tok('b'), p_platform: 'web' }), 'device_tokens_platform_check');
});
test('58.5–58.6 a phone in Arabic', async () => {
  await devices.registerDeviceToken(U.stu1, { p_token: tok('b'), p_platform: 'android', p_locale: 'ar' });
  assert.equal((await db.collection(C.deviceTokens).doc(tok('b')).get()).get('locale'), 'ar');
});
test('58.7 unknown language refused', async () => {
  await fails(devices.registerDeviceToken(U.stu1, { p_token: tok('c'), p_platform: 'android', p_locale: 'en' }), 'device_tokens_locale_check');
});

// ── Before acceptance: no phone either way ──────────────────────────────
test('60–62 no contact before acceptance', async () => {
  assert.deepEqual(await apps.applicationContact(U.emp1, { p_application: appId('Serveur week-end', U.stu1) }), []);
  assert.deepEqual(await apps.applicationContact(U.stu1, { p_application: appId('Serveur week-end', U.stu1) }), []);
});
test('63–65 employers see their own applicants only', async () => {
  assert.equal((await apps.postApplicants(U.emp1, {})).filter((a) => a.student_id === U.stu1).length, 1);
  assert.equal((await apps.postApplicants(U.emp2, {})).length, 0);
});
test('applicants carry no phone or e-mail', async () => {
  for (const a of await apps.postApplicants(U.emp1, {})) {
    assert.equal(a.phone, undefined);
    assert.equal(a.email, undefined);
  }
});

// ── Status flow, acceptance, places ─────────────────────────────────────
test('70 opening marks it « Vue », and notifies nobody', async () => {
  await apps.markViewed(U.emp1, { id: appId('Serveur week-end', U.stu1) });
  assert.equal((await db.collection(C.applications).doc(appId('Serveur week-end', U.stu1)).get()).get('status'), 'viewed');
  assert.equal((await notes(U.stu1)).length, 0);
});
test('72 accept, and the student is notified', async () => {
  await apps.decide(U.emp1, { id: appId('Serveur week-end', U.stu1), accept: true });
  assert.deepEqual((await notes(U.stu1)).map((n) => `${n.kind} ${n.post_title}`), ['application_accepted Serveur week-end']);
});
test('71 cannot go back to « Vue »', async () => {
  await fails(apps.markViewed(U.emp1, { id: appId('Serveur week-end', U.stu1) }), 'invalid_transition');
});
test('73–75 phones revealed both ways, to them only', async () => {
  assert.deepEqual(await apps.applicationContact(U.stu1, { p_application: appId('Serveur week-end', U.stu1) }), [{ name: 'Café Test', phone: '+213770000001' }]);
  assert.deepEqual(await apps.applicationContact(U.emp1, { p_application: appId('Serveur week-end', U.stu1) }), [{ name: 'Amina Test', phone: '+213661000001' }]);
  assert.deepEqual(await apps.applicationContact(U.stu2, { p_application: appId('Serveur week-end', U.stu1) }), []);
});
test('76 one place taken', async () => {
  const p = await postOf('Serveur week-end');
  assert.equal(`${p.accepted_count}/${p.places} ${p.status}`, '1/2 open');
});
test('77–79 accepting the last place fills the post', async () => {
  await apps.apply(U.stu2, { post_id: ids['Serveur week-end'] });
  await apps.decide(U.emp1, { id: appId('Serveur week-end', U.stu2), accept: true });
  const p = await postOf('Serveur week-end');
  assert.equal(`${p.accepted_count}/${p.places} ${p.status}`, '2/2 filled');
});
const serveur = (o: Record<string, unknown> = {}) => draft({ title: 'Serveur week-end', pay_amount: 1500, pay_unit: 'service', places: 2, skills: ['service', 'cashier'], description: 'Service en salle le week-end.', ...o });
test('79.1–79.2 someone accepted: hours and pay stay', async () => {
  await fails(posts.updatePost(U.emp1, { id: ids['Serveur week-end'], post: serveur({ start_time: '09:00' }) }), 'post_has_accepted');
  await fails(posts.updatePost(U.emp1, { id: ids['Serveur week-end'], post: serveur({ pay_amount: 1000 }) }), 'post_has_accepted');
});
test('79.3 places never below the accepted count', async () => {
  await fails(posts.updatePost(U.emp1, { id: ids['Serveur week-end'], post: serveur({ places: 1 }) }), 'places_below_accepted');
});
test('79.4–79.5 one more place opens it again; back to 2: « Pourvue »', async () => {
  await posts.updatePost(U.emp1, { id: ids['Serveur week-end'], post: serveur({ places: 3 }) });
  assert.equal((await postOf('Serveur week-end')).status, 'open');
  await posts.updatePost(U.emp1, { id: ids['Serveur week-end'], post: serveur({ places: 2 }) });
  assert.equal((await postOf('Serveur week-end')).status, 'filled');
});
test('80 applying to a filled post refused', async () => {
  await fails(apps.apply(U.stu3, { post_id: ids['Serveur week-end'] }), 'post_not_open');
});
test('81 a filled post frees a slot for a new one', async () => {
  await create(U.emp1, 'Plonge dimanche', { pay_amount: 1200, days: 64, start_time: '10:00', end_time: '16:00' });
});
test('82–83 close a post; it stays closed and cannot be edited', async () => {
  await posts.closePost(U.emp1, { id: ids['Caisse samedi'] });
  assert.equal((await postOf('Caisse samedi')).status, 'closed');
  await fails(posts.updatePost(U.emp1, { id: ids['Caisse samedi'], post: draft({ title: 'Caisse samedi bis', category: 'sales', pay_amount: 2000, schedule: 'once', date_start: d(7), days: 0, start_time: '09:00', end_time: '17:00' }) }), 'post_not_open');
});
test('84 closed post leaves the feed', async () => {
  assert.ok(!(await feedTitles(U.stu3, {})).includes('Caisse samedi'));
});
test('85 its applicant still sees it in « Mes candidatures »', async () => {
  const a = (await apps.myApplications(U.stu2)).find((r) => r.title === 'Caisse samedi')!;
  assert.equal(`${a.status} ${a.post_status}`, 'sent closed');
});
test('86 employer counts applicants', async () => {
  const p = (await posts.employerPosts(U.emp1)).find((r) => r.title === 'Serveur week-end')!;
  assert.equal(`${p.applicants}/${p.new_applicants}`, '2/0');
});
test('87–87.1 applicants of all my posts, with their CV', async () => {
  const all = await apps.postApplicants(U.emp1, {});
  assert.equal(all.length, 3);
  const cvs = all.filter((a) => a.post_title === 'Serveur week-end').map((a) => a.cv_language ?? '-').sort().reverse();
  assert.deepEqual(cvs, ['fr', '-']);
});
test('87.5–87.6 decline (post closed meanwhile); the student got both decisions', async () => {
  await apps.decide(U.emp1, { id: appId('Caisse samedi', U.stu2), accept: false });
  const got = (await notes(U.stu2)).map((n) => `${n.kind} ${n.post_title}`).sort();
  assert.deepEqual(got, ['application_accepted Serveur week-end', 'application_declined Caisse samedi']);
});
const slots = { p_commune: 558, p_schedule: 'recurring', p_date_start: null, p_date_end: null, p_days: 96, p_start: '08:00', p_end: '14:00' };
test('88–89 students free within 10 km (count only, employers only)', async () => {
  // stu2 lives in Bab Ezzouar (free every morning); stu1 in Alger-Centre is
  // ~13 km away; stu3 has no free slot.
  assert.equal(await posts.availableStudents(U.emp1, slots), 1);
  assert.equal(await posts.availableStudents(U.stu1, slots), 0);
});

// ── D5 « Nous écrire » ──────────────────────────────────────────────────
test('89.1 a user writes to the team', async () => {
  await support.sendSupport(U.stu1, { subject: 'bug', message: 'La page ne se charge pas.' });
});
test('89.4 too short refused', async () => {
  await fails(support.sendSupport(U.stu1, { subject: 'other', message: 'aide' }), 'support_messages_message_check');
});
test('89.5 the 6th message of the day is refused', async () => {
  for (let i = 0; i < 4; i++) await support.sendSupport(U.stu1, { subject: 'other', message: 'Encore une question.' });
  await fails(support.sendSupport(U.stu1, { subject: 'other', message: 'Encore une question.' }), 'too_many_messages');
});

// ── Account deletion ────────────────────────────────────────────────────
test('92 a user with no role sees no student', async () => {
  assert.equal(await posts.availableStudents(U.out, slots), 0);
});
test('93–94.5 delete a student account: data gone, the place free again', async () => {
  await account.deleteMyAccount(U.stu1);
  assert.ok(!(await db.collection(C.students).doc(U.stu1).get()).exists);
  assert.equal((await db.collection(C.applications).where('student_id', '==', U.stu1).get()).size, 0);
  await assert.rejects(getAuth().getUser(U.stu1));
  const p = await postOf('Serveur week-end');
  assert.equal(`${p.accepted_count}/${p.places} ${p.status}`, '1/2 open');
});
test('95–96.5 delete an employer account: business, posts, tokens, notifications gone', async () => {
  await account.deleteMyAccount(U.emp1);
  assert.ok(!(await db.collection(C.employers).doc(U.emp1).get()).exists);
  assert.equal((await db.collection(C.posts).where('employer_id', '==', U.emp1).get()).size, 0);
  assert.equal((await db.collection(C.applications).where('employer_id', '==', U.emp1).get()).size, 0);
  assert.equal((await db.collection(C.deviceTokens).where('user_id', 'in', [U.stu1, U.emp1]).get()).size, 0);
  assert.equal((await db.collection(C.notifications).where('user_id', 'in', [U.stu1, U.emp1]).get()).size, 0);
});

// ── Optional description, nearby feed ───────────────────────────────────
test('140 a post without a description is accepted', async () => {
  await profile.saveEmployerProfile(U.emp3, { profile: { name: 'Plonge Test', activity: 'food', commune_id: 842, address: '1 cours de la Révolution' }, phone: '+213770000003' });
  await create(U.emp3, 'Plonge Annaba', { pay_amount: 1500, commune_id: 842, address: '1 cours de la Révolution', description: '' });
  assert.equal((await postOf('Plonge Annaba')).description, '');
});
test('141 « Pour toi » leaves out posts over 30 km away, « Tout » and its search keep them', async () => {
  assert.ok(!(await feedTitles(U.stu2, { p_kind: 'mission', p_for_you: true })).includes('Plonge Annaba'));
  assert.ok((await feedTitles(U.stu2, { p_kind: 'mission' })).includes('Plonge Annaba'));
  assert.ok((await feedTitles(U.stu2, { p_search: 'Plonge Annaba' })).includes('Plonge Annaba'));
});
test('142 that post is still returned when asked by id', async () => {
  assert.equal((await posts.feed(U.stu2, { p_id: ids['Plonge Annaba'] })).length, 1);
});

// ── C8 suggestions, invitations, « Visible » ────────────────────────────
const sug = async (who: string) => sugg.postSuggestions(who, { p_post: ids['Accueil C8'] });
test('150 emp2 posts a weekend-morning mission', async () => {
  await create(U.emp2, 'Accueil C8', { days: 96, start_time: '08:00', end_time: '12:00', commune_id: 556, address: '3 rue Larbi Ben Mhidi', places: 2 });
});
test('151–153 C8: a free student nearby, first name and initial only', async () => {
  const list = await sug(U.emp2);
  assert.deepEqual(list.filter((s) => s.student_id === U.stu2).map((s) => s.short_name), ['Karim T.']);
  assert.equal(list.filter((s) => s.student_id === U.stu3).length, 0);
  for (const s of list) assert.equal(s.full_name, undefined);
});
test('154–155 nobody else gets the post\'s suggestions', async () => {
  assert.equal((await sug(U.emp3)).length, 0);
  assert.equal((await sug(U.stu2)).length, 0);
});
test('156–157 invite a suggested student, not anyone else', async () => {
  await sugg.invite(U.emp2, { post_id: ids['Accueil C8'], student_id: U.stu2 });
  await sugg.invite(U.emp2, { post_id: ids['Accueil C8'], student_id: U.stu2 }); // twice: no error
  await fails(sugg.invite(U.emp2, { post_id: ids['Accueil C8'], student_id: U.stu3 }), 'cannot invite this student');
  assert.equal((await sug(U.emp2)).find((s) => s.student_id === U.stu2)!.invited, true);
});
test('158–159 the invited student sees the invitation, another does not', async () => {
  assert.equal((await sugg.myInvitations(U.stu2)).filter((i) => i.title === 'Accueil C8').length, 1);
  assert.equal((await sugg.myInvitations(U.stu3)).length, 0);
});
const stu2Profile = async (o: Record<string, unknown>) => {
  const p = (await profile.myStudentProfile(U.stu2))!;
  await profile.saveStudentProfile(U.stu2, { profile: { ...p, ...o }, phone: '+213661000002' });
};
test('160–162 « Visible par les employeurs » off hides them from C8', async () => {
  await stu2Profile({ visible_to_employers: false });
  assert.equal((await sug(U.emp2)).filter((s) => s.student_id === U.stu2).length, 0);
  await stu2Profile({ visible_to_employers: true });
});
test('163–165 once applied, they leave C8 and the invitation leaves B10', async () => {
  await apps.apply(U.stu2, { post_id: ids['Accueil C8'] });
  assert.equal((await sug(U.emp2)).filter((s) => s.student_id === U.stu2).length, 0);
  assert.equal((await sugg.myInvitations(U.stu2)).length, 0);
});

// ── « CV importé » (stu3) ───────────────────────────────────────────────
const pdf = Buffer.from('%PDF-1.4\n% test\n').toString('base64');
test('166 cannot join a CV file without having uploaded one', async () => {
  await fails(apps.apply(U.stu3, { post_id: ids['Accueil C8'], cv_file: true }), 'cv_file_missing');
});
test('167 upload: the file\'s name is saved on the profile; not a PDF or too big refused', async () => {
  await fails(cv.uploadCvFile(U.stu3, { name: 'cv.txt', bytes: Buffer.from('hello').toString('base64') }), 'cv_file_not_pdf');
  await fails(cv.uploadCvFile(U.stu3, { name: 'big.pdf', bytes: Buffer.alloc(cv.MAX_BYTES + 1, 0x25).toString('base64') }), 'cv_file_too_big');
  await cv.uploadCvFile(U.stu3, { name: 'Mon CV.pdf', bytes: pdf });
  assert.equal(await cv.myCvFileName(U.stu3), 'Mon CV.pdf');
});
test('168 the file and the drawn CV cannot both be joined', async () => {
  await fails(apps.apply(U.stu3, { post_id: ids['Accueil C8'], cv_file: true, cv_language: 'fr' }), 'applications_cv_one');
});
test('169–170 the student joins their CV file; C6 / C7 see it', async () => {
  await apps.apply(U.stu3, { post_id: ids['Accueil C8'], cv_file: true });
  const a = (await apps.postApplicants(U.emp2, { p_post: ids['Accueil C8'] })).find((r) => r.student_id === U.stu3)!;
  assert.equal(a.cv_file, true);
});
test('171–172 that employer may read the file, another may not', async () => {
  assert.equal(await cv.downloadCvFile(U.emp2, { student_id: U.stu3 }), pdf);
  assert.equal(await cv.downloadCvFile(U.emp3, { student_id: U.stu3 }), null);
  assert.equal(await cv.downloadCvFile(U.stu3, { student_id: U.stu3 }), pdf);
});
test('175 an employer cannot upload a CV', async () => {
  await fails(cv.uploadCvFile(U.emp2, { name: 'cv.pdf', bytes: pdf }), 'permission denied');
});
test('remove: name and file gone', async () => {
  await cv.removeCvFile(U.stu3);
  assert.equal(await cv.myCvFileName(U.stu3), null);
  assert.equal(await cv.downloadCvFile(U.stu3, { student_id: U.stu3 }), null);
});

// ── A6 role, set once ───────────────────────────────────────────────────
test('A6: a new account has no role, chooses one once', async () => {
  const fresh = `fresh-${run}`;
  assert.deepEqual(await profile.myProfile(fresh), { role: null, phone: null, locale: null });
  await profile.setRole(fresh, { role: 'student' });
  await profile.setRole(fresh, { role: 'student' });
  await fails(profile.setRole(fresh, { role: 'employer' }), 'role already chosen');
  await account.deleteMyAccount(fresh);
});

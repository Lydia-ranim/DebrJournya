// node --test supabase/functions/push/push_test.ts   (Node ≥ 23: runs TS as is)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { base64url, isDeadToken, sameSecret, send, signedJwt } from './fcm.ts';
import { fcmMessage, localeOf, textsFor, type Notification } from './messages.ts';

const n = (kind: Notification['kind'], extra: Partial<Notification> = {}): Notification => ({
  id: 'n1', user_id: 'u1', kind, application_id: 'a1', post_id: 'p1',
  post_title: ' Serveur week-end ', ...extra,
});

test('texts: each kind in both languages, title isolated, no extra data', () => {
  for (const kind of ['application_received', 'application_accepted', 'application_declined'] as const) {
    for (const locale of ['fr', 'ar'] as const) {
      const { title, body } = textsFor(n(kind), locale);
      assert.ok(title.length > 0);
      assert.ok(body.includes('⁨Serveur week-end⁩'), body);
    }
  }
  assert.equal(textsFor(n('application_accepted'), 'fr').title, 'Candidature acceptée');
  assert.equal(textsFor(n('application_declined'), 'ar').title, 'لم يُقبل طلبك');
});

test('language: ar, else fr', () => {
  assert.equal(localeOf('ar'), 'ar');
  assert.equal(localeOf('fr'), 'fr');
  assert.equal(localeOf(null), 'fr');
  assert.equal(localeOf('en'), 'fr');
});

test('FCM message: data the app reads (PushTarget.fromData), strings only', () => {
  const m = fcmMessage(n('application_received'), 'fr', 'tok');
  assert.equal(m.token, 'tok');
  assert.deepEqual(m.data, { kind: 'application_received', application_id: 'a1', post_id: 'p1' });
  assert.equal(m.android.notification.tag, 'a1');
  const bare = fcmMessage(n('application_declined', { application_id: null, post_id: null }), 'ar', 't');
  assert.deepEqual(bare.data, { kind: 'application_declined' });
  assert.equal(bare.android.notification.tag, 'n1');
});

test('dead tokens: UNREGISTERED or 404, not other errors', () => {
  const unregistered = { error: { status: 'NOT_FOUND', details: [{ errorCode: 'UNREGISTERED' }] } };
  assert.equal(isDeadToken(404, unregistered), true);
  assert.equal(isDeadToken(404, { error: { status: 'NOT_FOUND' } }), true);
  assert.equal(isDeadToken(400, { error: { status: 'INVALID_ARGUMENT', details: [{ errorCode: 'INVALID_ARGUMENT' }] } }), false);
  assert.equal(isDeadToken(503, { error: { status: 'UNAVAILABLE' } }), false);
  assert.equal(isDeadToken(500, null), false);
});

test('secret check', () => {
  assert.equal(sameSecret('abc', 'abc'), true);
  assert.equal(sameSecret('abd', 'abc'), false);
  assert.equal(sameSecret('ab', 'abc'), false);
  assert.equal(sameSecret('abcd', 'abc'), false);
  assert.equal(sameSecret('', ''), false); // no secret set: refuse everything
});

async function account() {
  const keys = await crypto.subtle.generateKey(
    { name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' },
    true, ['sign', 'verify']);
  const der = new Uint8Array(await crypto.subtle.exportKey('pkcs8', keys.privateKey));
  const b64 = btoa(String.fromCharCode(...der)).replace(/(.{64})/g, '$1\n');
  return {
    keys,
    account: {
      project_id: 'debr-test',
      client_email: 'push@debr-test.iam.gserviceaccount.com',
      private_key: `-----BEGIN PRIVATE KEY-----\n${b64}\n-----END PRIVATE KEY-----\n`,
    },
  };
}

test('JWT: RS256, Google claims, verifiable signature', async () => {
  const { keys, account: a } = await account();
  const jwt = await signedJwt(a, 1_000_000_000);
  const [h, c, s] = jwt.split('.');
  const decode = (p: string) =>
    JSON.parse(Buffer.from(p.replace(/-/g, '+').replace(/_/g, '/'), 'base64').toString());
  assert.deepEqual(decode(h), { alg: 'RS256', typ: 'JWT' });
  assert.deepEqual(decode(c), {
    iss: a.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: 1_000_000,
    exp: 1_003_600,
  });
  const sig = Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64');
  const ok = await crypto.subtle.verify('RSASSA-PKCS1-v1_5', keys.publicKey, sig,
    new TextEncoder().encode(`${h}.${c}`));
  assert.equal(ok, true);
  assert.ok(!/[+/=]/.test(jwt));
  assert.equal(base64url(new Uint8Array([251, 255])), '-_8');
});

test('JWT: a key pasted with its line breaks written as \\n still signs', async () => {
  // The Supabase dashboard can keep the JSON's « \\n » as two characters.
  const { keys, account: a } = await account();
  const pasted = { ...a, private_key: a.private_key.replace(/\n/g, '\\n') };
  assert.ok(pasted.private_key.includes('\\n') && !pasted.private_key.includes('\n'));
  const [h, c, s] = (await signedJwt(pasted, 1_000_000_000)).split('.');
  const sig = Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64');
  assert.equal(await crypto.subtle.verify('RSASSA-PKCS1-v1_5', keys.publicKey, sig,
    new TextEncoder().encode(`${h}.${c}`)), true);
});

test('JWT: a damaged key names what is wrong, never the key itself', async () => {
  const { account: a } = await account();
  const doubled = { ...a, private_key: a.private_key.replace(/\n/g, '\\\\n') };
  await signedJwt(doubled); // a backslash too many before each n: still a key
  const quoted = { ...a, private_key: `"${a.private_key}"` };
  await assert.rejects(signedJwt(quoted), (e: Error) => {
    assert.match(e.message, /FCM_SERVICE_ACCOUNT/);
    assert.match(e.message, /unexpected: U\+0022/);
    assert.ok(!e.message.includes(a.private_key.split('\n')[1].slice(0, 12)));
    return true;
  });
});

test('send: posts to the project, sorts the answer', async () => {
  const { account: a } = await account();
  const calls: { url: string; init: RequestInit }[] = [];
  const answer = (status: number, body: unknown) => (async (url: string, init: RequestInit) => {
    calls.push({ url, init });
    return new Response(JSON.stringify(body), { status });
  }) as typeof fetch;
  const msg = fcmMessage(n('application_accepted'), 'fr', 'tok');
  assert.equal(await send(a, 'acc', msg, answer(200, { name: 'x' })), 'sent');
  assert.equal(calls[0].url, 'https://fcm.googleapis.com/v1/projects/debr-test/messages:send');
  assert.equal((calls[0].init.headers as Record<string, string>).Authorization, 'Bearer acc');
  assert.deepEqual(JSON.parse(calls[0].init.body as string), { message: msg });
  assert.equal(await send(a, 'acc', msg,
    answer(404, { error: { status: 'NOT_FOUND', details: [{ errorCode: 'UNREGISTERED' }] } })), 'dead');
  const quiet = console.error;
  console.error = () => {};
  try {
    assert.equal(await send(a, 'acc', msg, answer(503, { error: { status: 'UNAVAILABLE' } })), 'failed');
  } finally {
    console.error = quiet;
  }
});

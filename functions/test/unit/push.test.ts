// Push texts and payloads (former supabase/functions/push/push_test.ts).
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { fcmMessage, localeOf, textsFor, type Notification } from '../../src/push/messages';

const n = (kind: Notification['kind'], extra: Partial<Notification> = {}): Notification => ({
  id: 'n1', user_id: 'u1', kind, application_id: 'a1', post_id: 'p1',
  post_title: ' Serveur week-end ', ...extra,
});

test('texts: each kind in both languages, title isolated', () => {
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
  assert.equal(m.android.priority, 'high');
  const bare = fcmMessage(n('application_declined', { application_id: null, post_id: null }), 'ar', 't');
  assert.deepEqual(bare.data, { kind: 'application_declined' });
  assert.equal(bare.android.notification.tag, 'n1');
});

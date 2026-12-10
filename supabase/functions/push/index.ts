// Edge Function « push »: sends one row of public.notifications to the
// user's phones. Called by the database (private.send_push, pg_net) with
// { notification_id } and the header x-push-secret. Deploy with
//   supabase functions deploy push --no-verify-jwt
// Secrets: PUSH_SECRET (same value as Vault « push_secret ») and
// FCM_SERVICE_ACCOUNT (the Firebase service-account JSON). Setup steps:
// Docs/setup/push_notifications.md.
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { accessToken, sameSecret, send, type ServiceAccount } from './fcm.ts';
import { fcmMessage, localeOf, type Notification } from './messages.ts';

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'method' }, 405);
  const secret = Deno.env.get('PUSH_SECRET') ?? '';
  if (!sameSecret(req.headers.get('x-push-secret') ?? '', secret)) {
    return json({ error: 'unauthorized' }, 401);
  }
  const { notification_id: id } = await req.json().catch(() => ({}));
  if (typeof id !== 'string') return json({ error: 'notification_id' }, 400);

  const db = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false } },
  );
  const { data: n, error } = await db.from('notifications')
    .select('id, user_id, kind, application_id, post_id, post_title')
    .eq('id', id).maybeSingle<Notification>();
  if (error) return json({ error: error.message }, 500);
  if (!n) return json({ sent: 0, gone: true });

  const tokens = await db.from('device_tokens').select('token, locale').eq('user_id', n.user_id);
  if (tokens.error) return json({ error: tokens.error.message }, 500);
  if (!tokens.data.length) return json({ sent: 0 });

  const account = JSON.parse(Deno.env.get('FCM_SERVICE_ACCOUNT') ?? 'null') as ServiceAccount | null;
  if (!account) return json({ error: 'FCM_SERVICE_ACCOUNT not set' }, 500);
  const access = await accessToken(account);

  const results = await Promise.all(tokens.data.map(async ({ token, locale }) =>
    [token, await send(account, access, fcmMessage(n, localeOf(locale), token))] as const));
  const dead = results.filter(([, r]) => r === 'dead').map(([t]) => t);
  if (dead.length) await db.from('device_tokens').delete().in('token', dead);
  return json({
    sent: results.filter(([, r]) => r === 'sent').length,
    removed: dead.length,
    failed: results.filter(([, r]) => r === 'failed').length,
  });
});
